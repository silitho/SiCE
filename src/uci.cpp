// SiCE – layer 1: UCI protocol (SPEC sections 3, 4, 5, 17).
#include "uci.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <iostream>
#include <random>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <sstream>

#include "evaluate.h"
#include "online.h"
#include "options.h"
#include "output.h"
#include "params.h"
#include "pgnplayer.h"
#include "profile_parser.h"
#include "syzygy.h"
#include "textencoding.h"
#include "bitbase.h"
#include "sysmem.h"
#include "tune.h"
#include "tools.h"
#include "tt.h"

namespace sice {

std::vector<std::string> tokenize(const std::string& s) {
    std::istringstream is(s);
    std::vector<std::string> t;
    std::string w;
    while (is >> w) t.push_back(w);
    return t;
}

Engine::Engine() {
    registerOptions();
    TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
    newGame();
}

Engine::~Engine() {
    {
        std::lock_guard<std::mutex> lk(xbPonderMtx_);
        xbPonderQuit_ = true;
    }
    xbPonderCv_.notify_all();
    if (xbPonderThread_.joinable()) xbPonderThread_.join();
    search_.stop();
    search_.wait();
}

// FR-141 (ME-132): SiCE resigns when its last three game searches all scored at or below
// -Resign threshold (only with "Can resign").
bool Engine::wantsResign() const {
    if (!options.getBool("Can resign") || ownScores_.size() < 3) return false;
    const int limit = -static_cast<int>(options.getInt("Resign threshold"));
    for (std::size_t i = ownScores_.size() - 3; i < ownScores_.size(); ++i)
        if (ownScores_[i] > limit) return false;
    return true;
}

// FR-141: SiCE offers a draw in a dead position: tablebase draw at the root, or from move 40 on
// five own searches in a row within +-0.10; at most once every 20 plies.
bool Engine::wantsDrawOffer() {
    const int ply = 2 * (pos_.fullmoveNumber() - 1) + (pos_.sideToMove() == Color::BLACK ? 1 : 0);
    if (ply - lastDrawOfferPly_ < 20 || ownScores_.empty()) return false;
    bool dead = search_.rootTbWdl() == 0;
    if (!dead && pos_.fullmoveNumber() >= 40 && ownScores_.size() >= 5) {
        dead = true;
        for (std::size_t i = ownScores_.size() - 5; i < ownScores_.size(); ++i)
            if (std::abs(ownScores_[i]) > 10) dead = false;
    }
    if (dead) lastDrawOfferPly_ = ply;
    return dead;
}

// FR-141: a draw offer is accepted if the last own score is not better than the value of a draw
// for SiCE (-Contempt).
bool Engine::acceptsDraw() const {
    if (ownScores_.empty()) return false;
    return ownScores_.back() <= -static_cast<int>(options.getInt("Contempt"));
}

void Engine::registerOptions() {
    auto info = [](const std::string& s) { out::line("info string " + s); };

    options.add("Hash", OptionType::Spin, "64", 1, 65536, [this](const Option& o) {
        if (search_.searching()) pendingHash_ = true;
        else TT.resize(static_cast<std::size_t>(o.asInt()));
    });
    options.add("Threads", OptionType::Spin, "1", 1, 256, [](const Option& o) { TT.setClearThreads(static_cast<int>(o.asInt())); });
    // FR-107, SPEC EXT-20: NUMA thread binding and large pages
    Option& numa = options.add("NumaPolicy", OptionType::Combo, "auto", 0, 0, [info](const Option& o) {
        sysmem::setNumaPolicy(toLower(o.value));
        info("numa: " + std::to_string(sysmem::numaNodes()) + " node(s), binding " +
             (sysmem::bindingActive() ? "on" : "off"));
    });
    numa.vars = {"auto", "none"};
    options.add("Large Pages", OptionType::Check, "true", 0, 0, [this, info](const Option& o) {
        TT.setLargePages(o.asBool());
        if (search_.searching()) {
            pendingHash_ = true;
            return;
        }
        TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
        info(std::string("large pages: ") + (TT.usingLargePages() ? "on" : "off"));
    });
    options.add("Clear Hash", OptionType::Button, "", 0, 0, [this](const Option&) {
        if (!search_.searching()) TT.clear();
    });
    // Persistent hash (FR-99, SPEC EXT-12)
    options.add("Hash File", OptionType::String, "sice.hash");
    options.add("Save Hash to File", OptionType::Button, "", 0, 0, [this, info](const Option&) {
        if (search_.searching()) {
            info("error: the hash cannot be saved during a search");
            return;
        }
        const std::string path = options.getString("Hash File");
        std::string err;
        if (TT.save(path, err)) info("hash saved: " + path + " (" + std::to_string(TT.sizeMb()) + " MB)");
        else info("error: " + err);
    });
    options.add("Load Hash from File", OptionType::Button, "", 0, 0, [this, info](const Option&) {
        if (search_.searching()) {
            info("error: the hash cannot be loaded during a search");
            return;
        }
        const std::string path = options.getString("Hash File");
        std::string err;
        if (!TT.load(path, err)) {
            info("error: " + err);
            return;
        }
        // The table takes the size of the file; Hash reports it (without resizing again).
        const std::size_t mb = std::max<std::size_t>(1, TT.sizeMb());
        options.set("Hash", std::to_string(mb), true);
        pendingHash_ = false;
        info("hash loaded: " + path + " (" + std::to_string(mb) + " MB)");
    });
    options.add("Never Clear Hash", OptionType::Check, "false");
    options.add("MultiPV", OptionType::Spin, "1", 1, 256);
    // Analysis options (FR-115, FR-116, FR-119, SPEC EXT-49)
    options.add("MultiPV_cp", OptionType::Spin, "0", 0, 10000);
    options.add("FiftyMoveDistance", OptionType::Spin, "50", 5, 50);
    options.add("White Contempt", OptionType::Check, "false");
    options.add("Detect Fortress", OptionType::Check, "false");  // FR-172, SPEC EXT-74
    options.add("Avoid Repetitions", OptionType::Check, "false");  // FR-180, SPEC EXT-89
    options.add("Swindle", OptionType::Check, "false");  // FR-113, SPEC EXT-50
    options.add("Ponder", OptionType::Check, "false");
    options.add("Move Overhead", OptionType::Spin, "50", 0, 5000);
    options.add("Minimum Thinking Time", OptionType::Spin, "20", 0, 5000);  // FR-97
    options.add("nodestime", OptionType::Spin, "0", 0, 10000);              // FR-97
    options.add("UCI_Chess960", OptionType::Check, "false");
    options.add("UCI_LimitStrength", OptionType::Check, "false", 0, 0, [this](const Option&) {
        loadLevel();
        updateStrength(true);
    });
    options.add("UCI_Elo", OptionType::Spin, "2800", 800, 2800, [this](const Option&) {
        loadLevel();
        updateStrength(true);
    });
    options.add("SimulateThinkingTime", OptionType::Check, "true");  // FR-98
    // Human errors (FR-121, SPEC EXT-55): knowledge loss and a root error window by UCI_Elo.
    options.add("HumanErrors", OptionType::Check, "false", 0, 0, [this](const Option&) { updateStrength(true); });
    options.add("MoveError", OptionType::Spin, "0", 0, 1000, [this](const Option&) { updateStrength(true); });
    options.add("BlunderError", OptionType::Spin, "0", 0, 2000, [this](const Option&) { updateStrength(true); });
    options.add("BlunderPercent", OptionType::Spin, "0", 0, 100, [this](const Option&) { updateStrength(true); });
    options.add("Adaptive Strength", OptionType::Check, "false", 0, 0, [this](const Option&) {  // FR-103
        adaptiveOffset_ = 0;
        updateStrength(false);
    });
    // Strength from game to game (FR-181, SPEC EXT-90)
    options.add("Adapt Between Games", OptionType::Check, "false", 0, 0, [this](const Option&) {
        loadLevel();
        updateStrength(false);
    });
    options.add("StrengthFile", OptionType::String, "sice-strength.lrn", 0, 0, [this](const Option&) {
        loadLevel();
        updateStrength(false);
    });
    options.add("OwnBook", OptionType::Check, "false");
    options.add("MainBookFile", OptionType::String, "", 0, 0, [this](const Option& o) { openBook(mainBook_, o.value); });
    options.add("GuideBookFile", OptionType::String, "", 0, 0, [this](const Option& o) { openBook(guideBook_, o.value); });
    // BookFile is an alias of MainBookFile (SPEC section 5); not listed separately.
    options.add("BookFile", OptionType::String, "", 0, 0, [](const Option& o) {
        options.set("MainBookFile", o.value.empty() ? "<empty>" : o.value);
    }).hidden = true;
    options.add("BookFilter", OptionType::Spin, "20", 0, 100);
    options.add("BookBestMove", OptionType::Check, "false");
    // Rodent book options (FR-56, FR-60, SPEC EXT-42)
    options.add("UseBook", OptionType::Check, "true");
    options.add("VerboseBook", OptionType::Check, "false");
    options.add("BookDepth", OptionType::Spin, "0", 0, 500);  // plies, 0 = no limit
    // Book learning (FR-63, SPEC EXT-43)
    options.add("BookLearning", OptionType::Check, "false");
    options.add("BookLearnFile", OptionType::String, "sice.lrn", 0, 0, [this](const Option&) { learnLoaded_ = false; });
    // Position learning (FR-120, SPEC EXT-56)
    options.add("PositionLearning", OptionType::Check, "false");
    options.add("PositionLearnFile", OptionType::String, "sice-positions.lrn", 0, 0,
                [this](const Option&) { posLearnLoaded_ = false; });
    options.add("PositionLearnMargin", OptionType::Spin, "50", 10, 1000);
    options.add("SyzygyPath", OptionType::String, "", 0, 0, [this](const Option& o) {
        if (search_.searching()) {
            out::line("info string error: SyzygyPath cannot be changed during a search");
            return;
        }
        if (o.value.empty()) {
            tb::init("");
            return;
        }
        if (tb::init(o.value))
            out::line("info string syzygy: " + std::to_string(tb::tableCount()) + " tables, max " +
                      std::to_string(tb::largest()) + " pieces");
        else
            out::line("info string error: no Syzygy tables found in " + o.value);
    });
    options.add("SyzygyProbeDepth", OptionType::Spin, "1", 1, 100);  // FR-53, SPEC EXT-27
    options.add("SyzygyProbeLimit", OptionType::Spin, "7", 0, 7);
    options.add("Syzygy50MoveRule", OptionType::Check, "true");
    options.add("Bitbases", OptionType::Check, "true", 0, 0,  // FR-105, SPEC EXT-18
                [](const Option& o) { bitbase::setEnabled(o.asBool()); });
    // Online services (ME-54, SPEC EXT-08): only in builds with SICE_ONLINE=ON, default off.
    if (online::available()) {
        options.add("OnlineBook", OptionType::Check, "false");
        options.add("OnlineBookLimit", OptionType::Spin, "20", 0, 500);
        options.add("OnlineSyzygy", OptionType::Check, "false");
    }
    options.add("PersonalityFile", OptionType::String, "", 0, 0, [this](const Option& o) {
        if (search_.searching()) {
            out::line("info string error: PersonalityFile cannot be changed during a search");
            return;
        }
        applyProfile(o.value);
    });
    // Personality (FR-56, SPEC EXT-07): the profiles in profiles/ next to the program as a list.
    // <none> changes nothing, so that a GUI sending all options does not undo PersonalityFile.
    Option& personality = options.add("Personality", OptionType::Combo, "<none>", 0, 0, [this](const Option& o) {
        if (o.value == "<none>") return;
        if (search_.searching()) {
            out::line("info string error: Personality cannot be changed during a search");
            return;
        }
        // With basic.ini the list shows the aliases of the active set (Rodent), else file names.
        std::string file;
        if (!personalitySets_.empty()) {
            for (const auto& e : personalitySets_.sets[personalitySets_.used].entries)
                if (e.first == o.value) file = e.second;
        } else {
            file = profilePath(o.value);
        }
        if (file.empty()) {
            out::line("info string error: unknown personality: " + o.value);
            return;
        }
        applyProfile(file);
    });
    (void)personality;
    personalitySets_ = loadPersonalitySets();
    fillPersonalityList();
    // PersonalitySet (Rodent): only if basic.ini asks for it with GUI_PERSONALITYSET. The GUI has
    // to read the options again to see the new Personality list (no UCI message for that).
    if (personalitySets_.guiOption && !personalitySets_.empty()) {
        Option& set = options.add("PersonalitySet", OptionType::Combo,
                                  personalitySets_.sets[personalitySets_.used].name, 0, 0, [this](const Option& o) {
                                      for (std::size_t i = 0; i < personalitySets_.sets.size(); ++i)
                                          if (personalitySets_.sets[i].name == o.value) {
                                              personalitySets_.used = static_cast<int>(i);
                                              fillPersonalityList();
                                          }
                                  });
        for (const auto& st : personalitySets_.sets) set.vars.push_back(st.name);
    }
    options.add("NpsLimit", OptionType::Spin, "0", 0, 5000000, [this](const Option&) { updateStrength(false); });
    options.add("EvalBlur", OptionType::Spin, "0", 0, 5000000, [this](const Option&) { updateStrength(false); });
    options.add("SearchSkill", OptionType::Spin, "10", 0, 10);
    options.add("Selectivity", OptionType::Spin, "175", 10, 500);
    options.add("SlowMover", OptionType::Spin, "100", 10, 500);
    options.add("Contempt", OptionType::Spin, "0", -500, 500);
    // Analysis mode (FR-52, SPEC EXT-40): no own book and no contempt while a GUI analyses.
    options.add("UCI_AnalyseMode", OptionType::Check, "false");
    options.add("UCI_ShowWDL", OptionType::Check, "false");  // FR-54, SPEC EXT-41
    options.add("NormalizeEval", OptionType::Check, "false");  // FR-117, SPEC EXT-53
    // Rodent options (FR-56, FR-82, SPEC EXT-42)
    options.add("PrintPv", OptionType::Check, "true");
    options.add("Taunting", OptionType::Check, "false");
    // Language of explain, why and hint (FR-193, SPEC EXT-99)
    Option& language = options.add("Language", OptionType::Combo, "English", 0, 0, [](const Option& o) {
        if (o.value == "German") sysmem::useUtf8Console();
    });
    language.vars = {"English", "German"};
    // FR-141 (ME-132): resignation in XBoard and console games (not used in UCI mode).
    options.add("Can resign", OptionType::Check, "false");
    options.add("Resign threshold", OptionType::Spin, "700", 100, 10000);
    Option& castle = options.add("CastleNotation", OptionType::Combo, "move", 0, 0, [](const Option& o) {
        setCastleNotation(o.value == "O-O" ? CastleNotation::OO
                          : o.value == "take" ? CastleNotation::TakeRook
                                              : CastleNotation::KingMove);
    });
    castle.vars = {"move", "O-O", "take"};
    options.add("Variety", OptionType::Spin, "0", 0, 100);  // FR-102, SPEC EXT-15
    options.add("Skill Level", OptionType::Spin, "20", 0, 20);  // FR-81, SPEC EXT-44
    // Armageddon (FR-101, SPEC EXT-14): a draw counts as a loss for the side that must win.
    Option& arma = options.add("Armageddon", OptionType::Combo, "Off");
    arma.vars = {"Off", "White Must Win", "Black Must Win"};
    // Opponent-dependent contempt (FR-100, SPEC EXT-13)
    options.add("UCI_Opponent", OptionType::String, "", 0, 0, [this](const Option&) { reportOpponent(); });
    options.add("UCI_RatingAdv", OptionType::Spin, "0", -10000, 10000, [this](const Option&) {
        ratingAdvSet_ = true;
        reportOpponent();
    });
    // Information about SiCE for the GUI (FR-166, SPEC EXT-79). Read-only: a GUI that sends its stored
    // options back must not bring in the text of an older version.
    options.add("UCI_EngineAbout", OptionType::String,
                "SiCE " SICE_VERSION " by Silitho, license GPL-3, https://github.com/silitho/SiCE")
        .readOnly = true;
    options.add("RandomSeed", OptionType::Spin, "0", 0, 2147483647, [this](const Option&) { newGame(); });
    options.add("Debug Log File", OptionType::String, "", 0, 0, [info](const Option& o) {
        if (!out::setLogFile(o.value)) info("error: cannot open log file: " + o.value);
    });
    options.add("Minimal Reporting", OptionType::Spin, "0", 0, 100);  // FR-104, SPEC EXT-17
    // Tunable search constants (FR-109, SPEC EXT-22): hidden unless built with SICE_TUNE.
#ifdef SICE_TUNE
    constexpr bool tuneHidden = false;
#else
    constexpr bool tuneHidden = true;
#endif
#define SICE_TUNE_OPTION(name, def, lo, hi, step)                                                   \
    options.add(#name, OptionType::Spin, #def, lo, hi, [](const Option& o) {                       \
        tune::name = static_cast<int>(o.asInt());                                                  \
    }).hidden = tuneHidden;
    SICE_TUNABLES(SICE_TUNE_OPTION)
#undef SICE_TUNE_OPTION
    // Analysis switches (FR-95, SPEC EXT-06)
    options.add("Tactical Mode", OptionType::Check, "false");
    options.add("Tactical Threads", OptionType::Spin, "0", 0, 255);  // FR-178, SPEC EXT-95
    options.add("Use LMR", OptionType::Check, "true");
    options.add("Null Move Pruning", OptionType::Check, "true");
    options.add("Reduction", OptionType::Spin, "100", 0, 200);
    // Monte Carlo tree search (FR-96, SPEC EXT-09)
    options.add("Use MCTS", OptionType::Check, "false");
    options.add("MCTS Explore", OptionType::Spin, "4", 0, 1000);
    options.add("MCTS Hash", OptionType::Spin, "64", 1, 4096);
    registerEvalOptions(options);  // Rodent evaluation parameters (SPEC section 10)

    // Strength and style options that a personality profile may set (PRF-02, PRF-05).
    for (const char* n : {"UCI_LimitStrength", "UCI_Elo", "NpsLimit", "EvalBlur", "SearchSkill", "Selectivity",
                          "SlowMover", "Contempt", "BookFilter", "MainBookFile", "GuideBookFile", "UseBook", "HumanErrors",
                          "MoveError", "BlunderError", "BlunderPercent"})
        options.find(n)->profile = true;
}

void Engine::fillPersonalityList() {
    Option* p = options.find("Personality");
    if (!p) return;
    p->vars = {"<none>"};
    if (personalitySets_.empty()) {
        for (const auto& n : listProfiles()) p->vars.push_back(n);
    } else {
        for (const auto& e : personalitySets_.sets[personalitySets_.used].entries) p->vars.push_back(e.first);
    }
    p->value = "<none>";
}

SearchSettings Engine::currentSettings() const {
    SearchSettings s;
    s.threads = static_cast<int>(options.getInt("Threads"));
    s.multiPV = static_cast<int>(options.getInt("MultiPV"));
    s.moveOverhead = options.getInt("Move Overhead");
    s.slowMover = static_cast<int>(options.getInt("SlowMover"));
    s.showWdl = options.getBool("UCI_ShowWDL");
    s.normalizeEval = options.getBool("NormalizeEval");
    // Skill Level (FR-81): at least 4 lines to choose from, search depth 1 + level.
    s.skillLevel = static_cast<int>(options.getInt("Skill Level"));
    if (s.skillLevel < 20) {
        s.multiPV = std::max(s.multiPV, 4);
        s.maxDepth = 1 + s.skillLevel;
    }
    // Human errors (FR-121): the error window needs lines to choose from.
    s.knowledge = strength_.knowledge;
    s.moveError = strength_.moveError;
    s.blunderError = strength_.blunderError;
    s.blunderPercent = strength_.blunderPercent;
    if (s.moveError > 0 || s.blunderError > 0) s.multiPV = std::max(s.multiPV, 4);
    s.printPv = options.getBool("PrintPv");
    s.taunting = options.getBool("Taunting");
    s.multiPvCp = static_cast<int>(options.getInt("MultiPV_cp"));
    s.fiftyPlies = 2 * static_cast<int>(options.getInt("FiftyMoveDistance"));
    s.whiteContempt = options.getBool("White Contempt");
    s.swindle = options.getBool("Swindle");
    s.detectFortress = options.getBool("Detect Fortress");
    s.avoidRepetitions = options.getBool("Avoid Repetitions");
    s.analyseMode = options.getBool("UCI_AnalyseMode");
    // With White Contempt the contempt also stays in analysis (FR-119).
    s.contempt = (options.getBool("UCI_AnalyseMode") && !s.whiteContempt)
                     ? 0
                     : static_cast<int>(
                           std::clamp<std::int64_t>(options.getInt("Contempt") + opponentContempt(), -500, 500));
    s.npsLimit = strength_.nps;
    s.npsFromElo = strength_.limited;
    s.evalBlur = strength_.blur;
    s.searchSkill = static_cast<int>(options.getInt("SearchSkill"));
    s.selectivity = static_cast<int>(options.getInt("Selectivity"));
    s.randomSeed = gameSeed_;
    s.tbProbeLimit = static_cast<int>(options.getInt("SyzygyProbeLimit"));
    s.tbProbeDepth = static_cast<int>(options.getInt("SyzygyProbeDepth"));
    s.tbRule50 = options.getBool("Syzygy50MoveRule");
    s.useSyzygy = tb::largest() > 0 && s.tbProbeLimit > 0;
    s.useBitbases = options.getBool("Bitbases");
    s.tactical = options.getBool("Tactical Mode");
    s.tacticalThreads = static_cast<int>(options.getInt("Tactical Threads"));
    s.useLmr = options.getBool("Use LMR");
    s.useNullMove = options.getBool("Null Move Pruning");
    s.reduction = static_cast<int>(options.getInt("Reduction"));
    s.minThinkingTime = options.getInt("Minimum Thinking Time");
    s.nodestime = static_cast<int>(options.getInt("nodestime"));
    s.simulateThinking = strength_.limited && options.getBool("SimulateThinkingTime");
    s.variety = static_cast<int>(options.getInt("Variety"));
    s.minimalReporting = static_cast<int>(options.getInt("Minimal Reporting"));
    {
        const std::string a = toLower(options.getString("Armageddon"));
        s.armageddon = a == "white must win" ? 1 : a == "black must win" ? 2 : 0;
    }
    s.useMcts = options.getBool("Use MCTS");
    s.mctsExplore = static_cast<int>(options.getInt("MCTS Explore"));
    s.mctsHashMb = static_cast<int>(options.getInt("MCTS Hash"));
    return s;
}

void Engine::ensureLearning() {
    if (learnLoaded_) return;
    const std::string file = options.getString("BookLearnFile");
    if (!learning_.load(file)) out::line("info string error: cannot read book learning file: " + file);
    learnLoaded_ = true;
}

// Book learning: counts the score of the last game search, once and only if `side` made it.
void Engine::countSearchForLearning(int side) {
    if (!learnPending_ || search_.searching()) return;
    learnPending_ = false;
    const auto& rm = search_.lastRootMoves();
    if (side == lastSearchSide_ && !rm.empty() && rm[0].score != -VALUE_INF)
        learning_.searchScore(rm[0].score - rm[0].varietyBonus);
}

void Engine::newGame() {
    // Book learning: a game that ended early still rates its book moves (at least 2 scores).
    // No further `go` follows, so the last search of the game is counted here.
    if (learnLoaded_ && options.getBool("BookLearning")) {
        countSearchForLearning(learnSide_);
        learning_.finishGame();
    }
    learnPending_ = false;
    learning_.newGame();
    ownScores_.clear();
    lastDrawOfferPly_ = -1000;
    drawOffered_ = false;
    posLearnHavePrev_ = false;
    onlineBookOut_ = false;
    adaptiveOffset_ = 0;
    lastWasGameSearch_ = false;
    levelCounted_ = false;
    levelMoves_ = 0;
    levelSide_ = -1;
    levelMoveNo_ = 0;
    levelPonder_ = false;
    levelVerdict_ = 0;
    loadLevel();
    const std::int64_t seed = options.find("RandomSeed") ? options.getInt("RandomSeed") : 0;
    if (seed != 0) {
        gameSeed_ = static_cast<std::uint64_t>(seed);
    } else {
        std::random_device rd;
        gameSeed_ = (static_cast<std::uint64_t>(rd()) << 32) ^ rd();
    }
    updateStrength(false);
}

void Engine::applyProfile(const std::string& file) {
    loadingProfile_ = true;
    if (loadProfile(options, file)) activeProfile_ = file;
    loadingProfile_ = false;
    // Profile options were reset without callbacks: bring books and strength in line.
    openBook(guideBook_, options.getString("GuideBookFile"), true);
    openBook(mainBook_, options.getString("MainBookFile"), true);
    updateStrength(false);
}

void Engine::openBook(PolyglotBook& book, const std::string& name, bool missingIsFine) {
    const BookStatus status = book.open(name);
    // While a profile loads, nothing is reported: applyProfile opens the books again at the end.
    if (status == BookStatus::Ok || loadingProfile_) return;
    if (status == BookStatus::Empty) out::line("info string error: book is empty: " + name);
    else if (status == BookStatus::Damaged) out::line("info string error: book is damaged: " + name);
    // Profiles name Rodent's own book paths; a missing book there is not an error (PRF-03).
    else if (!missingIsFine) out::line("info string error: book not found: " + name);
}

std::vector<std::string> Engine::bookLines() const {
    std::vector<std::string> lines;
    for (const PolyglotBook* b : {&guideBook_, &mainBook_}) {
        if (!b->isOpen()) continue;
        const auto entries = b->probe(pos_);
        const long long total = totalWeight(entries);
        for (const auto& e : entries)
            lines.push_back(pos_.toUci(e.move) + " " + std::to_string(weightPercent(e.weight, total)) + "%");
        if (!lines.empty()) break;
    }
    return lines;
}

std::string Engine::bookOffReason() const {
    if (!options.getBool("OwnBook")) return "OwnBook is off";
    // UseBook (Rodent, FR-56, SPEC EXT-42) switches the book off as well, e.g. from a profile.
    if (!options.getBool("UseBook")) return "UseBook is off";
    if (options.getBool("UCI_AnalyseMode")) return "UCI_AnalyseMode is on";
    if (options.getBool("UCI_Chess960") || pos_.chess960()) return "Chess960";
    const int ply = (pos_.fullmoveNumber() - 1) * 2 + (pos_.sideToMove() == Color::BLACK ? 1 : 0);
    if (strength_.bookDepth < 256 && ply >= strength_.bookDepth)  // BOK-08
        return strength_.limited ? "book depth of the limited strength reached" : "book depth of the NpsLimit reached";
    const std::int64_t maxPly = options.getInt("BookDepth");  // FR-60
    if (maxPly > 0 && ply >= maxPly) return "BookDepth reached";
    return {};
}

Move Engine::bookMove() const {
    if (!bookOffReason().empty()) return Move(Move::NO_MOVE);
    const int filter = static_cast<int>(options.getInt("BookFilter"));
    const bool best = options.getBool("BookBestMove");
    const bool verbose = options.getBool("VerboseBook");
    for (const PolyglotBook* b : {&guideBook_, &mainBook_}) {
        if (!b->isOpen()) continue;
        const auto entries = b->probe(pos_);
        if (verbose && !entries.empty()) {
            // VerboseBook: all book moves of this position with weight and share.
            const long long total = totalWeight(entries);
            std::string line = "info string book " + std::string(b == &guideBook_ ? "guide" : "main") + ":";
            for (const auto& e : entries)
                line += " " + pos_.toUci(e.move) + " " + std::to_string(e.weight) + " (" +
                        std::to_string(weightPercent(e.weight, total)) + "%)";
            out::line(line);
        }
        auto weighted = entries;
        if (options.getBool("BookLearning") && learnLoaded_) learning_.adjust(pos_.key(), weighted);
        const Move m = chooseBookMove(weighted, filter, best, gameSeed_ ^ pos_.key());
        if (m != Move::NO_MOVE) return m;
    }
    return Move(Move::NO_MOVE);
}

// Online services (ME-54, SPEC EXT-08). Asked only for a real game move: a clock or movetime,
// no depth/nodes/mate/searchmoves limit, MultiPV 1, standard chess, at least 5 s left on the
// own clock. Any failure falls back silently to the normal search.
bool Engine::onlineMove(const SearchLimits& lim) {
    if (!online::available()) return false;
    const bool book = options.getBool("OnlineBook") && !options.getBool("UCI_AnalyseMode");
    const bool tbOn = options.getBool("OnlineSyzygy");
    if (!book && !tbOn) return false;
    if (!(lim.clockGiven || lim.movetime > 0) || lim.depth || lim.nodes || lim.mate || !lim.searchmoves.empty())
        return false;
    if (options.getInt("MultiPV") != 1 || options.getBool("UCI_Chess960") || pos_.chess960()) return false;
    const int us = pos_.sideToMove() == Color::BLACK ? 1 : 0;
    if (lim.clockGiven && lim.time[us] < 5000) return false;
    Movelist legal;
    pos_.legalMoves(legal);
    if (legal.empty()) return false;

    const std::string fen = pos_.fen();
    std::istringstream fs(fen);
    std::string field, castling;
    fs >> field >> field >> castling;
    const int pieces = pos_.pieceCount();

    if (tbOn && pieces <= 7 && castling == "-" && pieces > tb::largest()) {
        const TimePoint t0 = nowMs();
        const online::Answer a = online::tablebase(fen);
        const Move m = a.ok ? pos_.parseUci(a.move) : Move(Move::NO_MOVE);
        if (m != Move::NO_MOVE) {
            const bool win = a.category.find("win") != std::string::npos && a.category != "cursed-win";
            const bool loss = a.category.find("loss") != std::string::npos && a.category != "blessed-loss";
            const int score = win ? VALUE_TB_WIN - 1 : loss ? -(VALUE_TB_WIN - 1) : 0;
            out::line("info string online syzygy: " + a.category + " dtz " + std::to_string(a.dtz));
            out::line("info depth 1 seldepth 1 multipv 1 score cp " + std::to_string(score) + " nodes 0 time " +
                      std::to_string(nowMs() - t0) + " pv " + pos_.toUciOut(m));
            out::line("bestmove " + pos_.toUciOut(m));
            return true;
        }
    }

    if (book && !onlineBookOut_) {
        const std::int64_t limit = options.getInt("OnlineBookLimit");
        if (limit == 0 || pos_.fullmoveNumber() <= limit) {
            const online::Answer a = online::bookMove(fen);
            const Move m = a.ok ? pos_.parseUci(a.move) : Move(Move::NO_MOVE);
            if (m != Move::NO_MOVE) {
                out::line("info string online book: " + pos_.toUci(m));
                out::line("bestmove " + pos_.toUciOut(m));
                return true;
            }
            onlineBookOut_ = true;  // out of the online book: no more queries until ucinewgame
        }
    }
    return false;
}

// FR-100: rating advantage of SiCE over the opponent. UCI_RatingAdv wins once a GUI has set it;
// otherwise the rating in UCI_Opponent ("<title> <rating|none> <computer|human> <name>") is
// compared with SiCE's own rating (UCI_Elo with limited strength, else 2800).
int Engine::ratingAdvantage(bool* known) const {
    if (known) *known = false;
    if (ratingAdvSet_) {
        if (known) *known = true;
        return static_cast<int>(options.getInt("UCI_RatingAdv"));
    }
    const auto tok = tokenize(options.getString("UCI_Opponent"));
    if (tok.size() < 2) return 0;
    int rating = 0;
    try {
        std::size_t used = 0;
        rating = std::stoi(tok[1], &used);
        if (used != tok[1].size()) return 0;
    } catch (...) {
        return 0;  // "none" or no number
    }
    if (known) *known = true;
    // The option itself, not the randomly scattered Elo of STR-02 (ME-215).
    const int own = strength_.limited ? static_cast<int>(options.getInt("UCI_Elo")) + levelOffset_ : 2800;
    return own - rating;
}

// Extra contempt from the rating advantage: 1 cp per 10 Elo, at most +-50 cp.
int Engine::opponentContempt() const { return std::clamp(ratingAdvantage() / 10, -50, 50); }

void Engine::reportOpponent() {
    bool known = false;
    const int adv = ratingAdvantage(&known);
    if (!known) return;
    const int c = opponentContempt();
    out::line("info string opponent: rating advantage " + std::to_string(adv) + " contempt " + (c > 0 ? "+" : "") +
              std::to_string(c));
}

namespace {
// ME-330: speed and noise of the UCI_Elo levels, measured at 10 s + 0.1 s against Stockfish 19 with
// limited strength (SPEC STR-02). Up to about 1000 nodes per second the speed makes no measurable
// difference in blitz, because depth 1 is never throttled, so only the blur separates the levels
// there. Between two rows the speed grows geometrically and the blur linearly.
struct Level {
    int elo, nps, blur;
};
constexpr Level LEVELS[] = {
    {800, 14, 940},
    {1000, 20, 650},
    {1200, 38, 360},
    {1400, 96, 100},
    {1500, 171, 0},
    {1600, 2800, 0},
    {1800, 6400, 0},
    {2000, 11200, 0},
    {2200, 19500, 0},
    {2400, 40500, 0},
    {2600, 86000, 0},
    {2800, 216000, 0},
};

// The row at or below `elo` that has a successor; `elo` is within the table.
const Level* levelRow(int elo) {
    const Level* l = LEVELS;
    while (l + 2 < std::end(LEVELS) && elo >= l[1].elo) ++l;
    return l;
}

int levelNps(int elo) {
    const Level* l = levelRow(elo);
    const double part = static_cast<double>(elo - l->elo) / (l[1].elo - l->elo);
    return static_cast<int>(std::lround(l->nps * std::pow(static_cast<double>(l[1].nps) / l->nps, part)));
}

int levelBlur(int elo) {
    const Level* l = levelRow(elo);
    return l->blur + (l[1].blur - l->blur) * (elo - l->elo) / (l[1].elo - l->elo);
}
}  // namespace

void Engine::updateStrength(bool report) {
    if (!options.find("EvalBlur")) return;  // still registering options
    Strength st;
    st.limited = options.getBool("UCI_LimitStrength");
    if (st.limited) {
        // Speed and blur come from the measured LEVELS, the book depth from Rodent IV. The Elo is
        // scattered by up to +-25 before the speed is computed (reproducible via RandomSeed).
        // FR-103: with Adaptive Strength the offset from the game so far is added.
        int eloIn = static_cast<int>(options.getInt("UCI_Elo")) + levelOffset_;  // FR-181
        if (options.find("Adaptive Strength") && options.getBool("Adaptive Strength"))
            eloIn = std::clamp(eloIn + adaptiveOffset_, 800, 2800);
        std::mt19937_64 rng(gameSeed_ ^ 0x5DEECE66DULL);
        const int use = std::clamp(eloIn - 25 + static_cast<int>(rng() % 51), 800, 2800);
        st.baseElo = eloIn;
        st.elo = use;
        st.nps = levelNps(use);
        st.blur = levelBlur(eloIn);
    } else {
        st.nps = options.getInt("NpsLimit");
        st.blur = static_cast<int>(options.getInt("EvalBlur"));
    }
    st.bookDepth = (st.nps == 0 || st.nps > 100000) ? 256 : static_cast<int>(st.nps * 256 / 100000);
    // Human errors (FR-121): with HumanErrors the Elo sets the knowledge and the error windows;
    // MoveError, BlunderError and BlunderPercent above 0 take precedence (also without a limit).
    if (options.find("BlunderPercent")) {
        if (st.limited && options.getBool("HumanErrors")) {
            const int below = std::max(0, 2200 - st.elo);  // Elo below 2200
            st.knowledge = std::clamp(100 - below * 60 / 1400, 40, 100);
            st.moveError = std::min(below / 14, 100);
            st.blunderError = std::min(below / 3, 450);
            st.blunderPercent = std::min(below / 100, 14);
        }
        if (options.getInt("MoveError") > 0) st.moveError = static_cast<int>(options.getInt("MoveError"));
        if (options.getInt("BlunderError") > 0) st.blunderError = static_cast<int>(options.getInt("BlunderError"));
        if (options.getInt("BlunderPercent") > 0) st.blunderPercent = static_cast<int>(options.getInt("BlunderPercent"));
    }
    strength_ = st;
    if (report)
        out::line("info string strength: elo " + (st.limited ? std::to_string(st.elo) : std::string("full")) +
                  " nps " + std::to_string(st.nps) + " blur " + std::to_string(st.blur) + " bookdepth " +
                  std::to_string(st.bookDepth) +
                  (st.knowledge < 100 || st.moveError > 0 || st.blunderError > 0
                       ? " knowledge " + std::to_string(st.knowledge) + " moveerror " + std::to_string(st.moveError) +
                             " blundererror " + std::to_string(st.blunderError) + " blunderpercent " +
                             std::to_string(st.blunderPercent)
                       : std::string()));
}

void Engine::applyTimeTrouble(SearchSettings& s, const SearchLimits& lim, Color us, TimePoint ownTime,
                              bool report) const {
    if (!strength_.limited || !options.getBool("HumanErrors")) return;
    if (!lim.clockGiven || lim.movetime > 0 || lim.infinite) return;
    const int side = us == Color::BLACK ? 1 : 0;
    const int trouble = timeTrouble(ownTime, lim.inc[side], lim.movestogo);
    // Up to twice the error window and three times the blunder rate. Values set by hand stay.
    if (options.getInt("MoveError") == 0) s.moveError += s.moveError * trouble / 100;
    if (options.getInt("BlunderPercent") == 0) s.blunderPercent += s.blunderPercent * 2 * trouble / 100;
    if (report && (s.moveError != strength_.moveError || s.blunderPercent != strength_.blunderPercent))
        out::line("info string time trouble: moveerror " + std::to_string(s.moveError) + " blunderpercent " +
                  std::to_string(s.blunderPercent));
}

void Engine::cmdUci() {
    uciMode_ = true;
    out::line(std::string("id name SiCE ") + SICE_VERSION);
    out::line("id author Silitho");
    for (const auto& l : options.uciLines()) out::line(l);
    out::line("uciok");
}

void Engine::cmdSetOption(const std::string& line) {
    std::string name, value;
    bool inValue = false;
    parseSetOption(line, name, value, inValue);
    if (name.empty()) {
        out::line("info string error: invalid setoption command");
        return;
    }
    Option* o = options.find(name);
    if (!o) {
        out::line("info string unknown option: " + name);
        return;
    }
    if (o->type != OptionType::Button && !inValue) {
        out::line("info string error: invalid value for " + o->name);
        return;
    }
    switch (options.set(name, value)) {
        case Options::SetResult::Ok: break;
        case Options::SetResult::Clamped:
            out::line("info string warning: " + o->name + " out of range, set to " + o->value);
            break;
        case Options::SetResult::Unknown: out::line("info string unknown option: " + name); break;
        case Options::SetResult::Invalid: out::line("info string error: invalid value for " + o->name); break;
    }
}

void Engine::cmdPosition(const std::vector<std::string>& tok) {
    if (tok.size() < 2) {
        out::line("info string error: invalid position command");
        return;
    }
    const bool c960 = options.getBool("UCI_Chess960");
    std::size_t i = 1;
    Position p;
    if (toLower(tok[1]) == "startpos") {
        p.setStartpos(c960);
        i = 2;
    } else if (toLower(tok[1]) == "fen") {
        std::string fen;
        for (i = 2; i < tok.size() && toLower(tok[i]) != "moves"; ++i) fen += (fen.empty() ? "" : " ") + tok[i];
        if (!p.setFen(fen, c960 || Position::fenLooksLike960(fen))) {
            out::line("info string error: invalid FEN");
            return;
        }
    } else {
        out::line("info string error: invalid position command");
        return;
    }
    if (i < tok.size() && toLower(tok[i]) == "moves") {
        for (++i; i < tok.size(); ++i) {
            Move m = p.parseUci(tok[i]);
            if (m == Move::NO_MOVE) {
                out::line("info string error: illegal move " + tok[i]);
                break;
            }
            p.makeMove(m);
        }
    }
    pos_ = p;
}

void Engine::cmdGo(const std::vector<std::string>& tok) {
    SearchLimits lim;
    auto num = [&](std::size_t& i) -> std::int64_t {
        if (i + 1 >= tok.size()) return 0;
        try {
            return std::stoll(tok[++i]);
        } catch (...) {
            return 0;
        }
    };
    for (std::size_t i = 1; i < tok.size(); ++i) {
        const std::string t = toLower(tok[i]);
        if (t == "wtime") lim.time[0] = std::max<std::int64_t>(0, num(i)), lim.clockGiven = true;
        else if (t == "btime") lim.time[1] = std::max<std::int64_t>(0, num(i)), lim.clockGiven = true;
        else if (t == "winc") lim.inc[0] = std::max<std::int64_t>(0, num(i));
        else if (t == "binc") lim.inc[1] = std::max<std::int64_t>(0, num(i));
        else if (t == "movestogo") lim.movestogo = static_cast<int>(num(i));
        else if (t == "movetime") lim.movetime = std::max<std::int64_t>(1, num(i));
        else if (t == "depth") lim.depth = static_cast<int>(std::clamp<std::int64_t>(num(i), 1, MAX_PLY - 1));
        else if (t == "nodes") lim.nodes = static_cast<std::uint64_t>(std::max<std::int64_t>(1, num(i)));
        else if (t == "mate") lim.mate = static_cast<int>(std::clamp<std::int64_t>(num(i), 1, MAX_PLY / 2));
        else if (t == "infinite") lim.infinite = true;
        else if (t == "ponder") lim.ponder = true;
        else if (t == "searchmoves") {
            while (i + 1 < tok.size()) {
                Move m = pos_.parseUci(tok[i + 1]);
                if (m == Move::NO_MOVE) break;
                lim.searchmoves.push_back(m);
                ++i;
            }
        }
    }
    if (search_.searching()) {
        search_.stop();
        search_.wait();
    }
    if (pendingHash_) {
        TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
        pendingHash_ = false;
    }
    const bool learn = options.getBool("BookLearning");
    if (learn) {
        ensureLearning();
        // The score of SiCE's previous game search rates the book moves of this game.
        countSearchForLearning(pos_.sideToMove() == Color::BLACK ? 1 : 0);
    }
    learnPending_ = false;
    const bool gameSearch = !lim.infinite && (lim.clockGiven || lim.movetime > 0);
    positionLearningBeforeSearch(gameSearch);
    noteUciSearch();
    adaptStrength();
    if (gameSearch) noteUciMove(lim.ponder);
    if (options.getBool("Bitbases")) bitbase::prepare(pos_);  // FR-105: tables for this endgame
    lastSearchSide_ = pos_.sideToMove() == Color::BLACK ? 1 : 0;
    const TimePoint ownTime = lim.time[lastSearchSide_];
    // Book probe before the search (BOK-02); not for analysis (infinite), pondering or a mate search.
    // With searchmoves the book is not asked, as its move may not be among the allowed ones (UCI-05).
    if (!lim.infinite && !lim.ponder && lim.mate == 0) {
        const Move bm = lim.searchmoves.empty() ? bookMove() : Move(Move::NO_MOVE);
        if (bm != Move::NO_MOVE) {
            if (learn && gameSearch) {
                learning_.bookMovePlayed(pos_.key(), bm);
                learnSide_ = lastSearchSide_;
            }
            if (strength_.limited && lim.clockGiven && lim.depth == 0 && lim.nodes == 0 && options.getBool("SimulateThinkingTime")) {
                // FR-98: the book move also takes some "thinking" time; the search has only
                // this move and ends at once, then waits.
                lim.searchmoves = {bm};
                search_.start(pos_, lim, currentSettings());  // not used by Adaptive Strength
                return;
            }
            out::line("bestmove " + pos_.toUciOut(bm));
            return;
        }
        const TimePoint t0 = nowMs();
        if (onlineMove(lim)) return;
        // Time spent on an unanswered online query counts against the clock.
        const int us = pos_.sideToMove() == Color::BLACK ? 1 : 0;
        if (lim.clockGiven) lim.time[us] = std::max<TimePoint>(1, lim.time[us] - (nowMs() - t0));
        if (lim.movetime > 0) lim.movetime = std::max<TimePoint>(1, lim.movetime - (nowMs() - t0));
    }
    lastWasGameSearch_ = gameSearch;
    learnPending_ = learn && gameSearch;
    SearchSettings set = currentSettings();
    if (lim.mate > 0) {  // FR-165: a mate search answers a question, so it is never weakened
        const int multiPV = set.multiPV;
        set = fullStrength(set);
        set.multiPV = multiPV;
    } else {
        applyTimeTrouble(set, lim, pos_.sideToMove(), ownTime, true);
    }
    search_.start(pos_, lim, set);
}

// FR-120 position learning, before every search: (1) if SiCE's previous own game search scored
// at least PositionLearnMargin cp below the own game search before it, its root is saved with
// its result; (2) the learned positions are loaded into the transposition table. Only at full
// strength and outside analysis, so that blurred or weakened scores are not learned.
void Engine::positionLearningBeforeSearch(bool gameSearch) {
    if (!options.getBool("PositionLearning")) return;
    if (!posLearnLoaded_) {
        const std::string file = options.getString("PositionLearnFile");
        if (!posLearning_.load(file)) out::line("info string error: cannot read position learning file: " + file);
        posLearnLoaded_ = true;
        posLearnHavePrev_ = false;
    }
    const auto& rm = search_.lastRootMoves();
    const int side = pos_.sideToMove() == Color::BLACK ? 1 : 0;
    if (lastWasGameSearch_ && side == lastSearchSide_ && !rm.empty() && rm[0].score != -VALUE_INF &&
        rm[0].move != Move::NO_MOVE && !strength_.limited && !options.getBool("UCI_AnalyseMode")) {
        const int score = std::abs(rm[0].score) < VALUE_TB_WIN_IN_MAX_PLY ? rm[0].score - rm[0].varietyBonus : rm[0].score;
        const int margin = static_cast<int>(options.getInt("PositionLearnMargin"));
        if (posLearnHavePrev_ && std::abs(score) < VALUE_TB_WIN_IN_MAX_PLY &&
            std::abs(posLearnPrev_) < VALUE_TB_WIN_IN_MAX_PLY && posLearnPrev_ - score >= margin &&
            search_.lastDepth() > 0) {
            if (posLearning_.record(posLearnRoot_, rm[0].move, score, search_.lastDepth()))
                out::line("info string position learning: score fell from " + std::to_string(posLearnPrev_) +
                          " to " + std::to_string(score) + ", position saved (" +
                          std::to_string(posLearning_.size()) + " learned)");
            else
                out::line("info string error: cannot write position learning file: " + posLearning_.file());
        }
        posLearnPrev_ = score;
        posLearnHavePrev_ = std::abs(score) < VALUE_TB_WIN_IN_MAX_PLY;
    } else if (gameSearch) {
        posLearnHavePrev_ = false;  // the chain of own game searches is broken
    }
    if (gameSearch) posLearnRoot_ = pos_.key();
    posLearning_.fillTT();
}

// FR-103: after each of SiCE's own searched moves the Elo offset follows the score of that
// search. Clearly better (> +150 cp): 50 Elo weaker; clearly worse (< -150 cp): 50 Elo
// stronger; otherwise 25 Elo back towards UCI_Elo. The offset stays within +-600.
void Engine::adaptStrength() {
    const bool had = lastWasGameSearch_;
    lastWasGameSearch_ = false;
    if (!had || !strength_.limited || !options.getBool("Adaptive Strength")) return;
    const int side = pos_.sideToMove() == Color::BLACK ? 1 : 0;
    const auto& rm = search_.lastRootMoves();
    if (side != lastSearchSide_ || rm.empty() || rm[0].score == -VALUE_INF) return;
    const int score = rm[0].score - rm[0].varietyBonus;
    int next = adaptiveOffset_;
    if (score > 150) next -= 50;
    else if (score < -150) next += 50;
    else if (next != 0) next += next > 0 ? -std::min(25, next) : std::min(25, -next);
    next = std::clamp(next, -600, 600);
    if (next == adaptiveOffset_) return;
    adaptiveOffset_ = next;
    updateStrength(false);
    out::line("info string adaptive strength: score " + std::to_string(score) + " elo " +
              std::to_string(strength_.baseElo) + " (offset " + std::to_string(adaptiveOffset_) + ")");
}

void Engine::cmdPerft(const std::vector<std::string>& tok, bool divide) {
    int depth = 1;
    if (tok.size() >= 2) {
        try {
            depth = std::stoi(tok[1]);
        } catch (...) {
            out::line("info string error: invalid depth");
            return;
        }
    }
    Position p = pos_;
    if (tok.size() >= 3) {
        std::string fen;
        for (std::size_t i = 2; i < tok.size(); ++i) fen += (fen.empty() ? "" : " ") + tok[i];
        if (!p.setFen(fen, options.getBool("UCI_Chess960") || Position::fenLooksLike960(fen))) {
            out::line("info string error: invalid FEN");
            return;
        }
    }
    std::ostringstream os;
    runPerft(p, std::max(0, depth), divide, os);
    std::istringstream is(os.str());
    std::string l;
    while (std::getline(is, l)) out::line(l);
}

EvalTrace Engine::traceEval() {
    // Asymmetric weights (Keep*, Own/Opp*) are applied as if SiCE played the side to move.
    const Color saved = programSide();
    setProgramSide(pos_.sideToMove());
    setEvalKnowledge(100);  // the full evaluation, also after a search with HumanErrors (FR-121)
    EvalTrace tr;
    evaluate(pos_, tr);
    setProgramSide(saved);
    return tr;
}

void Engine::cmdEval() {
    const EvalTrace tr = traceEval();
    const int blur = evalBlurOffset(pos_.key(), gameSeed_, strength_.blur);
    const int white = tr.total + blur;
    const int stm = pos_.sideToMove() == Color::WHITE ? white : -white;

    auto pad = [](const std::string& s, std::size_t w, bool right) {
        if (s.size() >= w) return s;
        return right ? std::string(w - s.size(), ' ') + s : s + std::string(w - s.size(), ' ');
    };
    out::line(pad("Term", 22, false) + pad("Mg", 8, true) + pad("Eg", 8, true) + pad("Blended", 10, true));
    for (int t = 0; t < T_NUM; ++t)
        out::line(pad(evalTermNames[t], 22, false) + pad(std::to_string(tr.mg[t]), 8, true) +
                  pad(std::to_string(tr.eg[t]), 8, true) + pad(std::to_string(tr.blended[t]), 10, true));
    if (tr.scale != 64) out::line("Draw scale: " + std::to_string(tr.scale) + "/64");
    out::line(pad("Total", 22, false) + pad("", 16, true) + pad(std::to_string(tr.total), 10, true));
    out::line("Phase: " + std::to_string(tr.phase) + "/24 (24 = opening, 0 = endgame)");
    const EvalParams& p = evalParams;
    out::line("Piece values Mg/Eg: P " + std::to_string(p[P_MID]) + "/" + std::to_string(p[P_END]) + "  N " +
              std::to_string(p[N_MID]) + "/" + std::to_string(p[N_END]) + "  B " + std::to_string(p[B_MID]) + "/" +
              std::to_string(p[B_END]) + "  R " + std::to_string(p[R_MID]) + "/" + std::to_string(p[R_END]) +
              "  Q " + std::to_string(p[Q_MID]) + "/" + std::to_string(p[Q_END]) + "  (Material " +
              std::to_string(p[W_MATERIAL]) + "%)");
    if (strength_.blur > 0) out::line("EvalBlur offset: " + std::to_string(blur));
    out::line("Eval (White): " + std::to_string(white));
    out::line("Eval (side to move): " + std::to_string(stm));
}

void Engine::cmdBench(int depth) {
    // TOOL-01: fixed positions, fixed depth, 1 thread, 16 MB hash, no book, no tablebases,
    // no strength limit. TT and history are cleared before each position, so the node count
    // depends only on the code and the evaluation parameters.
    if (search_.searching()) {
        search_.stop();
        search_.wait();
    }
    depth = std::clamp(depth, 1, MAX_PLY - 1);
    SearchSettings set = currentSettings();
    // bench is a single-thread signature; a Threads setting is ignored on purpose. Say so,
    // because bench with Threads = 4 is easily mistaken for a Lazy SMP measurement (ME-118).
    if (set.threads > 1)
        out::line("Note: bench always searches with 1 thread (Threads = " + std::to_string(set.threads) +
                  " is ignored). To measure Lazy SMP use: speedtest.");
    set.threads = 1;
    set.multiPV = 1;
    set.npsLimit = 0;
    set.evalBlur = 0;
    set.useSyzygy = false;
    set.useBitbases = false;
    set.knowledge = 100;
    set.moveError = 0;
    set.blunderError = 0;
    TT.resize(16);
    const auto& fens = benchPositions();
    std::uint64_t nodes = 0;
    const auto start = std::chrono::steady_clock::now();
    search_.setSilent(true);
    for (std::size_t i = 0; i < fens.size(); ++i) {
        Position p;
        p.setFen(fens[i]);
        TT.clear();
        search_.clear();
        SearchLimits lim;
        lim.depth = depth;
        search_.start(p, lim, set);
        search_.wait();
        nodes += search_.totalNodes();
        const auto& rms = search_.lastRootMoves();
        out::line("Position " + std::to_string(i + 1) + "/" + std::to_string(fens.size()) + ": " + fens[i] +
                  (rms.empty() ? std::string() : "  bestmove " + p.toUci(rms[0].move)));
    }
    search_.setSilent(false);
    const auto ms = std::max<long long>(
        1, std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start).count());
    TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
    pendingHash_ = false;
    out::line("Nodes: " + std::to_string(nodes));
    out::line("NPS: " + std::to_string(nodes * 1000 / static_cast<std::uint64_t>(ms)));
    out::line("Time: " + std::to_string(ms));
#ifdef SICE_CHECK_MOVEPICKER
    out::line(movePickerCheckSummary());
#endif
}

// FR-161, SPEC EXT-78: "speedtest [seconds]" measures the nodes per second over the bench
// positions, first with 1 thread and then with all threads of the option Threads (NFR-08).
// Every run gets the same time (default 10 s), shared equally by the positions. The hash table
// has at least 256 MB, so that a small Hash setting does not slow down many threads.
int Engine::cmdSpeedtest(const std::vector<std::string>& tok) {
    int seconds = 10;
    if (tok.size() > 1) {
        const std::string& v = tok[1];
        const bool number = v.size() <= 4 && std::all_of(v.begin(), v.end(), [](char c) { return c >= '0' && c <= '9'; });
        seconds = number ? std::atoi(v.c_str()) : 0;
    }
    if (tok.size() > 2 || seconds < 1 || seconds > 3600) {
        out::line("info string error: usage: speedtest [seconds per run, 1 to 3600]");
        return 2;
    }
    if (search_.searching()) {
        search_.stop();
        search_.wait();
    }
    // Full strength and the normal search, so that only the speed counts.
    SearchSettings set = currentSettings();
    set.multiPV = 1;
    set.npsLimit = 0;
    set.evalBlur = 0;
    set.maxDepth = 0;
    set.skillLevel = 20;
    set.knowledge = 100;
    set.moveError = 0;
    set.blunderError = 0;
    set.variety = 0;
    set.useMcts = false;
    set.useSyzygy = false;
    set.useBitbases = false;

    const int allThreads = set.threads;
    const auto hashMb = std::max<std::size_t>(256, static_cast<std::size_t>(options.getInt("Hash")));
    const auto& fens = benchPositions();
    SearchLimits lim;
    lim.movetime = std::max<TimePoint>(1, static_cast<TimePoint>(seconds) * 1000 / static_cast<TimePoint>(fens.size()));

    // Searches position i and returns the time it took in microseconds.
    auto searchPosition = [&](std::size_t i) {
        Position p;
        p.setFen(fens[i]);
        const auto start = std::chrono::steady_clock::now();
        search_.start(p, lim, set);
        search_.wait();
        return std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now() - start).count();
    };
    // One run over all positions; returns the nodes per second.
    auto run = [&](int threads) {
        set.threads = threads;
        searchPosition(0);  // not counted: creates the threads
        TT.clear();
        search_.clear();
        std::uint64_t nodes = 0;
        long long us = 0;
        for (std::size_t i = 0; i < fens.size(); ++i) {
            us += searchPosition(i);
            nodes += search_.totalNodes();
        }
        const auto ms = static_cast<std::uint64_t>(std::max<long long>(1, us / 1000));
        const std::uint64_t nps = nodes * 1000 / ms;
        out::line("Threads " + std::to_string(threads) + ": Nodes " + std::to_string(nodes) + "  Time " +
                  std::to_string(ms) + "  NPS " + std::to_string(nps));
        return nps;
    };

    TT.resize(hashMb);
    out::line("Speedtest: " + std::to_string(fens.size()) + " positions, " + std::to_string(seconds) +
              " s per run, Hash " + std::to_string(hashMb) + " MB");
    search_.setSilent(true);
    const std::uint64_t single = run(1);
    const std::uint64_t nps = allThreads > 1 ? run(allThreads) : single;
    search_.setSilent(false);
    search_.clear();
    TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
    pendingHash_ = false;

    if (allThreads > 1) {
        const std::uint64_t speedup = (nps * 100 + single / 2) / std::max<std::uint64_t>(1, single);  // hundredths
        const std::string cents = std::to_string(speedup % 100);
        out::line("Speedup: " + std::to_string(speedup / 100) + "." + (cents.size() < 2 ? "0" : "") + cents);
    } else {
        out::line("Note: Threads = 1, so there is no speedup to measure. Set Threads to the number of cores first.");
    }
    out::line("NPS: " + std::to_string(nps));
    return 0;
}

// FR-111, SPEC EXT-24: "makebook <pgn> <bin> [plies <n>] [min <n>] [side white|black|both]
// [player <name>]"; FR-176: the player filter.
int Engine::cmdMakeBook(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: makebook <pgn> <bin> [plies <n>] [min <n>] [side white|black|both] [player <name>]";
    if (tok.size() < 3) {
        out::line(usage);
        return 2;
    }
    BookMakeSettings s;
    for (std::size_t i = 3; i < tok.size();) {
        const std::string key = toLower(tok[i++]);
        if (key == "player") {
            s.player = takePlayerName(tok, i, {"plies", "min", "side", "player"});
            if (!s.player.empty()) continue;
            out::line(usage);
            return 2;
        }
        const std::string val = i < tok.size() ? toLower(tok[i++]) : std::string();
        const bool number = !val.empty() && val.size() <= 9 &&
                            std::all_of(val.begin(), val.end(), [](char c) { return c >= '0' && c <= '9'; });
        if ((key == "plies" || key == "min") && number) {
            const int n = std::atoi(val.c_str());
            if (key == "plies") s.maxPly = std::clamp(n, 1, 1000);
            else s.minGames = std::clamp(n, 1, 1000000);
        } else if (key == "side" && (val == "white" || val == "black" || val == "both")) {
            s.side = val == "white" ? 1 : val == "black" ? 2 : 0;
        } else {
            out::line(usage);
            return 2;
        }
    }
    const auto t0 = std::chrono::steady_clock::now();
    BookMakeReport r;
    std::string error;
    const bool ok = makePolyglotBook(tok[1], tok[2], s, r, error);
    const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - t0).count();
    if (r.games > 0)
        out::line("info string makebook: games " + std::to_string(r.games) + " used " + std::to_string(r.used) +
                  " skipped " + std::to_string(r.skipped) + " bad moves " + std::to_string(r.badMoves) +
                  " positions " + std::to_string(r.positions));
    if (!ok) {
        out::line("info string error: makebook: " + error);
        return 1;
    }
    out::line("info string makebook: wrote " + tok[2] + " entries " + std::to_string(r.entries) + " positions " +
              std::to_string(r.keys) + " time " + std::to_string(ms) + " ms");
    return 0;
}

// FR-108, SPEC EXT-21: "epd <file> [ms]" searches every EPD position for a fixed time
// (default 1000 ms) with the current settings (MultiPV 1) and counts the positions whose
// bestmove matches a "bm" move or avoids all "am" moves.
bool Engine::cmdEpd(const std::vector<std::string>& tok) {
    if (tok.size() < 2) {
        out::line("info string error: usage: epd <file> [ms per position]");
        return false;
    }
    std::int64_t ms = 1000;
    if (tok.size() > 2) {
        try {
            ms = std::clamp<std::int64_t>(std::stoll(tok[2]), 1, 3600000);
        } catch (...) {
            out::line("info string error: epd: invalid time " + tok[2]);
            return false;
        }
    }
    std::ifstream in(tok[1]);
    if (!in) {
        out::line("info string error: cannot read " + tok[1]);
        return false;
    }
    if (search_.searching()) {
        search_.stop();
        search_.wait();
    }
    if (pendingHash_) {
        TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
        pendingHash_ = false;
    }
    SearchSettings set = currentSettings();
    set.multiPV = 1;
    set.simulateThinking = false;
    auto trim = [](std::string s) {
        const auto a = s.find_first_not_of(" \t\r\n");
        if (a == std::string::npos) return std::string();
        return s.substr(a, s.find_last_not_of(" \t\r\n") - a + 1);
    };
    struct Item {
        std::string fen, id, bmText, amText;
        std::vector<Move> bm, am;
    };
    std::vector<Item> items;
    std::string line;
    int lineNo = 0;
    while (std::getline(in, line)) {
        ++lineNo;
        line = trim(line);
        if (line.empty() || line[0] == '#') continue;
        std::istringstream ls(line);
        std::string f[4];
        if (!(ls >> f[0] >> f[1] >> f[2] >> f[3])) {
            out::line("info string error: epd line " + std::to_string(lineNo) + ": incomplete position");
            continue;
        }
        Item it;
        it.fen = f[0] + " " + f[1] + " " + f[2] + " " + f[3] + " 0 1";
        Position p;
        if (!p.setFen(it.fen, Position::fenLooksLike960(it.fen))) {
            out::line("info string error: epd line " + std::to_string(lineNo) + ": invalid position");
            continue;
        }
        std::string rest;
        std::getline(ls, rest);
        std::stringstream ops(rest);
        std::string op;
        bool bad = false;
        while (std::getline(ops, op, ';')) {
            op = trim(op);
            if (op.empty()) continue;
            std::istringstream os(op);
            std::string code;
            os >> code;
            std::string arg;
            std::getline(os, arg);
            arg = trim(arg);
            if (code == "id") {
                if (arg.size() >= 2 && arg.front() == '"' && arg.back() == '"') arg = arg.substr(1, arg.size() - 2);
                it.id = arg;
            } else if (code == "bm" || code == "am") {
                std::istringstream ms_(arg);
                std::string mv;
                while (ms_ >> mv) {
                    std::string clean = mv;
                    while (!clean.empty() && (clean.back() == '+' || clean.back() == '#' || clean.back() == '!' || clean.back() == '?'))
                        clean.pop_back();
                    const Move m = p.parseMove(clean);
                    if (m == Move::NO_MOVE) {
                        out::line("info string error: epd line " + std::to_string(lineNo) + ": illegal move " + mv);
                        bad = true;
                        continue;
                    }
                    (code == "bm" ? it.bm : it.am).push_back(m);
                }
                (code == "bm" ? it.bmText : it.amText) = arg;
            }
        }
        if (bad || (it.bm.empty() && it.am.empty())) {
            if (!bad) out::line("info string error: epd line " + std::to_string(lineNo) + ": no bm or am");
            continue;
        }
        if (it.id.empty()) it.id = "line " + std::to_string(lineNo);
        items.push_back(std::move(it));
    }
    if (items.empty()) {
        out::line("info string error: no usable positions in " + tok[1]);
        return false;
    }
    int solved = 0;
    std::uint64_t nodes = 0;
    const auto start = std::chrono::steady_clock::now();
    search_.setSilent(true);
    for (std::size_t i = 0; i < items.size(); ++i) {
        const Item& it = items[i];
        Position p;
        p.setFen(it.fen, Position::fenLooksLike960(it.fen));
        TT.clear();
        search_.clear();
        SearchLimits lim;
        lim.movetime = ms;
        search_.start(p, lim, set);
        search_.wait();
        nodes += search_.totalNodes();
        const auto& rms = search_.lastRootMoves();
        const Move best = rms.empty() ? Move(Move::NO_MOVE) : rms[0].move;
        bool ok = best != Move::NO_MOVE;
        if (!it.bm.empty()) ok = ok && std::find(it.bm.begin(), it.bm.end(), best) != it.bm.end();
        if (!it.am.empty()) ok = ok && std::find(it.am.begin(), it.am.end(), best) == it.am.end();
        solved += ok;
        std::string want = it.bm.empty() ? "am " + it.amText : "bm " + it.bmText;
        if (!it.bm.empty() && !it.am.empty()) want += ", am " + it.amText;
        out::line(std::to_string(i + 1) + "/" + std::to_string(items.size()) + " " + it.id + ": " + want + "  played " +
                  (best == Move::NO_MOVE ? std::string("none") : p.toSan(best)) + (ok ? "  ok" : "  FAIL"));
    }
    search_.setSilent(false);
    const auto total = std::max<long long>(
        1, std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start).count());
    std::ostringstream pct;
    pct.setf(std::ios::fixed);
    pct.precision(1);
    pct << 100.0 * solved / static_cast<double>(items.size());
    out::line("Solved: " + std::to_string(solved) + "/" + std::to_string(items.size()) + " (" + pct.str() + " %)");
    out::line("Nodes: " + std::to_string(nodes));
    out::line("Time: " + std::to_string(total));
    return true;
}

// FR-109: the tunable search constants in the OpenBench SPSA input format
// (name, int, value, min, max, c_end, r_end). The current values are printed.
void Engine::cmdTune() {
#define SICE_TUNE_LINE(name, def, lo, hi, step)                                                       \
    out::line(std::string(#name) + ", int, " + std::to_string(tune::name) + ".0, " + std::to_string(lo) + \
              ".0, " + std::to_string(hi) + ".0, " + std::to_string(step) + ".0, 0.002");
    SICE_TUNABLES(SICE_TUNE_LINE)
#undef SICE_TUNE_LINE
}

int Engine::cmdCheckProfile(const std::vector<std::string>& tok) {
    std::string file;
    for (std::size_t i = 1; i < tok.size(); ++i) file += (file.empty() ? "" : " ") + tok[i];
    if (file.empty()) {
        out::line("info string error: checkprofile needs a file");
        return -1;
    }
    return checkProfile(options, file);
}

bool Engine::uciCommand(const std::string& rawLine) {
    std::string line = rawLine;
    while (!line.empty() && (line.back() == '\r' || line.back() == '\n')) line.pop_back();
    const auto tok = tokenize(line);
    if (tok.empty()) return true;
    const std::string cmd = toLower(tok[0]);

    if (cmd == "uci") cmdUci();
    else if (cmd == "isready") {
        if (pendingHash_ && !search_.searching()) {
            TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
            pendingHash_ = false;
        }
        out::line("readyok");
    } else if (cmd == "ucinewgame") {
        if (search_.searching()) {
            search_.stop();
            search_.wait();
        }
        finishUciGame();
        if (!options.getBool("Never Clear Hash")) TT.clear();  // FR-99
        search_.clear();
        newGame();
    } else if (cmd == "setoption") cmdSetOption(line);
    else if (cmd == "position") cmdPosition(tok);
    else if (cmd == "go") cmdGo(tok);
    else if (cmd == "stop") {
        search_.stop();
        search_.wait();
    } else if (cmd == "ponderhit") {
        levelPonder_ = false;
        search_.ponderhit();
    }
    else if (cmd == "quit") {
        search_.stop();
        search_.wait();
        return false;
    } else if (cmd == "d" || cmd == "print") cmdPrint(false, false);
    else if (cmd == "eval") cmdEval();
    else if (cmd == "explain") cmdExplain(tok);
    else if (cmd == "perft") cmdPerft(tok, false);
    else if (cmd == "divide") cmdPerft(tok, true);
    else if (cmd == "bench") cmdBench(tok.size() > 1 ? std::atoi(tok[1].c_str()) : 13);
    else if (cmd == "speedtest") cmdSpeedtest(tok);
    else if (cmd == "epd") cmdEpd(tok);
    else if (cmd == "makebook") cmdMakeBook(tok);
    else if (cmd == "annotate") cmdAnnotate(tok);
    else if (cmd == "puzzles") cmdPuzzles(tok);
    else if (cmd == "datagen") cmdDatagen(tok);
    else if (cmd == "tune") cmdTune();
    else if (cmd == "checkprofile") cmdCheckProfile(tok);
    else if (cmd == "fingerprint") cmdFingerprint(tok);
    else if (cmd == "playerstyle") cmdPlayerStyle(tok);
    else if (cmd == "montecarlo") cmdMonteCarlo(tok);
    else if (cmd == "debug" || cmd == "register") {
        // accepted and ignored
    } else out::line("info string unknown command: " + line);
    return true;
}

static bool first_token_is(const std::string& line, const char* word) {
    const auto t = tokenize(line);
    return !t.empty() && toLower(t[0]) == word;
}

void Engine::finishSearch(bool abort) {
    // The lock keeps the ponder starter (XBoard "hard") from starting or joining a search at the same
    // time: a ponder search started after the check below would never end (ME-268).
    std::lock_guard<std::mutex> cmd(xbCmdMutex_);
    if (abort || search_.limits.infinite || search_.ponderMode.load()) search_.stop();
    search_.wait();
    xb_.ponder = false;  // a ponder request that is still waiting starts nothing
}

int Engine::loop(const std::string& firstLine) {
    std::string line = firstLine;
    bool first = true;
    while (true) {
        if (!first) {
            if (!std::getline(std::cin, line)) {
                // EOF: a search with a natural end (depth, nodes, movetime, clock) is
                // allowed to finish and print its bestmove, so that piped input such as
                // "position startpos\ngo depth 5" works without a trailing quit.
                // Only "go infinite" and pondering are stopped, as they would never end.
                finishSearch(false);
                if (uciMode_) finishUciGame();
                return 0;
            }
        }
        first = false;
        toUtf8(line);  // Windows: paths typed or sent in the local code page (EXT-102)
        out::logInput(line);
        // "xboard" switches to the XBoard protocol (FR-110), "uci" to UCI.
        if (!uciMode_ && !xboardMode_ && first_token_is(line, "xboard")) xboardMode_ = true;
        if (!xboardMode_ && first_token_is(line, "uci")) uciMode_ = true;
        const bool goOn = xboardMode_ ? xboardCommand(line) : uciMode_ ? uciCommand(line) : consoleCommand(line);
        if (!goOn) {
            finishSearch(true);
            if (uciMode_) finishUciGame();
            return 0;
        }
    }
}

namespace {

const char* const kUsage =
    "usage: sice [options] [command [arguments]]\n"
    "\n"
    "Without a command SiCE starts normally: \"uci\" as first input starts the UCI protocol,\n"
    "\"xboard\" the XBoard protocol, any other input starts the console mode.\n"
    "\n"
    "Options (applied from left to right, before the command):\n"
    "  -h, --help              show this text and exit\n"
    "  -v, --version           show the version and exit\n"
    "  --hash <MB>             transposition table size (UCI option Hash)\n"
    "  --threads <n>           search threads (UCI option Threads)\n"
    "  --profile <file>        load a Rodent personality profile (PersonalityFile)\n"
    "  --book <file>           Polyglot opening book (MainBookFile, sets OwnBook = true)\n"
    "  --syzygy <path>         Syzygy tablebase folder(s) (SyzygyPath)\n"
    "  --option \"<name>=<value>\"  set any UCI option (repeatable)\n"
    "  --config <file>         read this startup file instead of sice.ini / ~/.sice.ini\n"
    "  --no-ini                do not read the startup file sice.ini / ~/.sice.ini\n"
    "\n"
    "Commands (SiCE exits afterwards):\n"
    "  bench [depth]           benchmark, default depth 13\n"
    "  speedtest [seconds]     nodes per second with 1 thread and with all threads (Threads),\n"
    "                          default 10 s per run\n"
    "  epd <file> [ms]         EPD test suite (bm/am), ms per position, default 1000\n"
    "  tune                    tunable search constants (SPSA input, OpenBench format)\n"
    "  makebook <pgn> <bin> [plies n] [min n] [side white|black|both] [player name]\n"
    "                          build a Polyglot book from PGN games (of one player)\n"
    "  annotate <pgn> <out> [time ms] [margin cp]\n"
    "                          annotate the games of a PGN file\n"
    "  puzzles <pgn> <out> [time ms] [margin cp]\n"
    "                          training positions from the games of a PGN file as EPD (bm)\n"
    "  datagen <out> <games> [depth n] [random n] [seed n] [threads n]\n"
    "                          self-play training data for the tuner (EPD with result and search score)\n"
    "  checkprofile <file>     check a personality profile (unknown keys, ranges, duplicates)\n"
    "  fingerprint <profile> [games n] [depth n] [seed n]\n"
    "                          style numbers from self-play, profile next to the defaults\n"
    "  playerstyle <pgn> <player> [positions n] [depth n]\n"
    "                          style numbers of a player from PGN games and the most similar profiles\n"
    "  perft <depth> [FEN]     leaf node count of the legal move tree\n"
    "  divide <depth> [FEN]    perft with one line per root move\n"
    "  eval [FEN]              static evaluation by term (default: start position)\n"
    "  explain [FEN]           the position in words\n"
    "\n"
    "Exit codes: 0 success, 1 command failed, 2 invalid arguments.";

int argError(const std::string& msg) {
    std::cerr << "error: " << msg << "\ntry 'sice --help'" << std::endl;
    return 2;
}

bool isNumber(const std::string& s) {
    if (s.empty()) return false;
    for (char c : s)
        if (c < '0' || c > '9') return false;
    return true;
}

}  // namespace

void Engine::setStartupOption(const std::string& name, const std::string& value, bool hasValue) {
    cmdSetOption("setoption name " + name + (hasValue ? " value " + value : std::string()));
    // ARG-03/ARG-07: a value from the command line becomes the reported default.
    if (Option* o = options.find(name); o && o->type != OptionType::Button) o->defaultValue = o->value;
}

std::string Engine::loadStartupFile(const std::string& path) {
    namespace fs = std::filesystem;
    std::vector<fs::path> candidates;
    if (!path.empty()) candidates.push_back(fs::path(path));
    else if (!executableDir().empty()) candidates.push_back(fs::path(executableDir()) / "sice.ini");
#if defined(_WIN32)
    const char* home = std::getenv("USERPROFILE");
    if (path.empty() && home && *home) candidates.push_back(fs::path(home) / "sice.ini");
#else
    const char* home = std::getenv("HOME");
    if (path.empty() && home && *home) candidates.push_back(fs::path(home) / ".sice.ini");
#endif
    for (const fs::path& p : candidates) {
        std::error_code ec;
        if (!fs::is_regular_file(p, ec)) continue;
        std::ifstream in(p);
        if (!in) continue;
        const std::string file = p.string();
        std::string raw;
        int lineNo = 0;
        while (std::getline(in, raw)) {
            ++lineNo;
            std::string line = raw;
            while (!line.empty() && (line.back() == '\r' || line.back() == '\n' || line.back() == ' ' || line.back() == '\t'))
                line.pop_back();
            std::size_t start = line.find_first_not_of(" \t");
            if (start == std::string::npos) continue;
            line = line.substr(start);
            if (line[0] == ';' || line[0] == '#') continue;
            std::string name, value;
            bool hasValue = false;
            if (toLower(line.substr(0, line.find_first_of(" \t"))) == "setoption") {
                parseSetOption(line, name, value, hasValue);
            } else if (const std::size_t eq = line.find('='); eq != std::string::npos) {
                name = line.substr(0, eq);
                value = line.substr(eq + 1);
                while (!name.empty() && (name.back() == ' ' || name.back() == '\t')) name.pop_back();
                const std::size_t v0 = value.find_first_not_of(" \t");
                value = v0 == std::string::npos ? std::string() : value.substr(v0);
                hasValue = true;
            }
            if (name.empty()) {
                out::line("info string warning: " + file + " line " + std::to_string(lineNo) + ": cannot read line: " + line);
                continue;
            }
            if (!options.find(name)) {
                out::line("info string warning: " + file + " line " + std::to_string(lineNo) + ": unknown option " + name);
                continue;
            }
            setStartupOption(name, value, hasValue);
        }
        return file;
    }
    return std::string();
}

int Engine::commandLine(int argc, char** argv) {
    std::vector<std::string> args;
    for (int i = 1; i < argc; ++i) args.emplace_back(argv[i]);

    // First pass: check the syntax of all options, so that nothing runs on an invalid call (ARG-10).
    std::size_t cmdIndex = args.size();
    for (std::size_t i = 0; i < args.size(); ++i) {
        const std::string& a = args[i];
        if (a.empty() || a[0] != '-') {
            cmdIndex = i;
            break;
        }
        if (a == "-h" || a == "--help" || a == "-v" || a == "--version" || a == "--no-ini") continue;
        if (a == "--hash" || a == "--threads" || a == "--profile" || a == "--book" || a == "--syzygy" ||
            a == "--option" || a == "--config") {
            if (i + 1 >= args.size()) return argError("missing value for " + a);
            if ((a == "--hash" || a == "--threads") && !isNumber(args[i + 1])) return argError(a + " needs a number");
            if (a == "--option") {
                const std::string& v = args[i + 1];
                const std::size_t eq = v.find('=');
                if (v.empty() || eq == 0) return argError("--option needs \"<name>=<value>\"");
            }
            ++i;
            continue;
        }
        return argError("unknown argument: " + a);
    }

    std::string cmd;
    std::vector<std::string> tok;
    if (cmdIndex < args.size()) {
        cmd = toLower(args[cmdIndex]);
        tok.assign(args.begin() + static_cast<std::ptrdiff_t>(cmdIndex), args.end());
        tok[0] = cmd;
        if (cmd != "bench" && cmd != "speedtest" && cmd != "perft" && cmd != "divide" && cmd != "eval" && cmd != "explain" && cmd != "epd" && cmd != "tune" &&
            cmd != "makebook" && cmd != "annotate" && cmd != "puzzles" && cmd != "datagen" && cmd != "checkprofile" && cmd != "fingerprint" &&
            cmd != "playerstyle")
            return argError("unknown command: " + args[cmdIndex]);
        if ((cmd == "perft" || cmd == "divide") && (tok.size() < 2 || !isNumber(tok[1])))
            return argError(cmd + " needs a depth: sice " + cmd + " <depth> [FEN]");
        if (cmd == "bench" && tok.size() > 1 && !isNumber(tok[1])) return argError("bench needs a number as depth");
        if (cmd == "checkprofile" && tok.size() < 2) return argError("checkprofile needs a file: sice checkprofile <file>");
        if (cmd == "epd" && (tok.size() < 2 || (tok.size() > 2 && !isNumber(tok[2]))))
            return argError("epd needs a file and an optional time in ms: sice epd <file> [ms]");
    }

    // Second pass: help and version end the program before anything else happens.
    for (std::size_t i = 0; i < cmdIndex; ++i) {
        const std::string& a = args[i];
        if (a == "-h" || a == "--help") {
            out::line(kUsage);
            return 0;
        }
        if (a == "-v" || a == "--version") {
            out::line(std::string("SiCE ") + SICE_VERSION);
            return 0;
        }
        if (a != "--hash" && a != "--threads" && a != "--profile" && a != "--book" && a != "--syzygy" &&
            a != "--option" && a != "--config")
            continue;
        ++i;
    }

    // Third pass: apply the options from left to right (ARG-08).
    for (std::size_t i = 0; i < cmdIndex; ++i) {
        const std::string& a = args[i];
        if (a.size() < 3 || a[1] != '-' || a == "--help" || a == "--version" || a == "--no-ini") continue;
        const std::string& v = args[++i];
        if (a == "--hash") setStartupOption("Hash", v, true);
        else if (a == "--threads") setStartupOption("Threads", v, true);
        else if (a == "--profile") cmdSetOption("setoption name PersonalityFile value " + v);
        else if (a == "--book") {
            setStartupOption("OwnBook", "true", true);
            setStartupOption("MainBookFile", v, true);
        } else if (a == "--syzygy") setStartupOption("SyzygyPath", v, true);
        else if (a == "--option") {
            const std::size_t eq = v.find('=');
            if (eq == std::string::npos) setStartupOption(v, "", false);
            else setStartupOption(v.substr(0, eq), v.substr(eq + 1), true);
        }
    }

    if (cmd.empty()) return -1;  // no command: start normally (MOD-01 to MOD-04)

    if (cmd == "perft" || cmd == "divide") {
        if (tok.size() >= 3) {
            std::string fen;
            for (std::size_t i = 2; i < tok.size(); ++i) fen += (fen.empty() ? "" : " ") + tok[i];
            Position p;
            if (!p.setFen(fen, options.getBool("UCI_Chess960") || Position::fenLooksLike960(fen))) {
                out::line("info string error: invalid FEN");
                return 1;
            }
        }
        cmdPerft(tok, cmd == "divide");
        return 0;
    }
    if (cmd == "bench") {
        cmdBench(tok.size() > 1 ? std::atoi(tok[1].c_str()) : 13);
        return 0;
    }
    if (cmd == "speedtest") return cmdSpeedtest(tok);
    if (cmd == "epd") return cmdEpd(tok) ? 0 : 1;
    if (cmd == "makebook") return cmdMakeBook(tok);
    if (cmd == "annotate") return cmdAnnotate(tok);
    if (cmd == "puzzles") return cmdPuzzles(tok);
    if (cmd == "datagen") return cmdDatagen(tok);
    if (cmd == "checkprofile") return cmdCheckProfile(tok) == 0 ? 0 : 1;
    if (cmd == "fingerprint") return cmdFingerprint(tok);
    if (cmd == "playerstyle") return cmdPlayerStyle(tok);
    if (cmd == "tune") {
        cmdTune();
        return 0;
    }
    // eval [FEN], explain [FEN]
    if (tok.size() > 1) {
        std::string fen;
        for (std::size_t i = 1; i < tok.size(); ++i) fen += (fen.empty() ? "" : " ") + tok[i];
        if (!pos_.setFen(fen, options.getBool("UCI_Chess960") || Position::fenLooksLike960(fen))) {
            out::line("info string error: invalid FEN");
            return 1;
        }
    }
    if (cmd == "explain") cmdExplain({cmd});
    else cmdEval();
    return 0;
}

}  // namespace sice
