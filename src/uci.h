// SiCE – layer 1: control (UCI protocol, options, console mode).
#pragma once

#include <condition_variable>
#include <mutex>
#include <thread>

#include <atomic>

#include <string>
#include <vector>

#include "book.h"
#include "booklearn.h"
#include "poslearn.h"
#include "position.h"
#include "profile_parser.h"
#include "search.h"

namespace sice {

// Result of a console game in PGN form ("1-0", "0-1", "1/2-1/2" or "*"), src/pgngame.cpp.
std::string pgnResult(const Position& pos);

class Engine {
   public:
    Engine();
    ~Engine();

    // Runs the input loop. `firstLine` is the already read first input line.
    // Returns the exit code.
    int loop(const std::string& firstLine);

    // Handles one UCI command line. Returns false on "quit".
    bool uciCommand(const std::string& line);

    // Command line calls: "sice bench [depth]" and "sice perft <depth> [FEN]".
    // Command line parameters (SPEC ARG-01 to ARG-10). Returns the exit code, or -1 if no
    // command was given and SiCE should start normally.
    int commandLine(int argc, char** argv);
    // FR-128: reads sice.ini next to the program or ~/.sice.ini (first found) before the command
    // line is applied; its values become the reported defaults. Returns the file read or "".
    // FR-167: with a path (--config <file>) only that file is read.
    std::string loadStartupFile(const std::string& path = std::string());

    Position& position() { return pos_; }
    SearchManager& search() { return search_; }
    SearchSettings currentSettings() const;
    void newGame();

    // Shared commands (UCI and console mode)
    void cmdPerft(const std::vector<std::string>& tok, bool divide);
    void cmdPrint(bool flipped, bool unicode);
    EvalTrace traceEval();  // full evaluation of pos_ by term, SiCE playing the side to move
    void cmdEval();
    int shortSearchScore() const;  // for cmdExplain
    void cmdExplain(const std::vector<std::string>& tok);  // FR-174: the position in words
    void cmdBench(int depth);
    int cmdSpeedtest(const std::vector<std::string>& tok);  // FR-161: 0 ok, 2 bad arguments
    // FR-108: EPD test suite (bm/am), fixed time per position. False if the file cannot be read.
    bool cmdEpd(const std::vector<std::string>& tok);
    int cmdMakeBook(const std::vector<std::string>& tok);  // FR-111: 0 ok, 1 failed, 2 bad arguments
    int cmdAnnotate(const std::vector<std::string>& tok);  // FR-112: 0 ok, 1 failed, 2 bad arguments
    int cmdPuzzles(const std::vector<std::string>& tok);   // FR-162: 0 ok, 1 failed, 2 bad arguments
    int cmdDatagen(const std::vector<std::string>& tok);   // FR-74: 0 ok, 1 failed, 2 bad arguments
    void cmdTune();  // FR-109: tunable search constants for SPSA
    int cmdCheckProfile(const std::vector<std::string>& tok);
    int cmdFingerprint(const std::vector<std::string>& tok);  // FR-131: style fingerprint
    int cmdPlayerStyle(const std::vector<std::string>& tok);  // FR-176: 0 ok, 1 failed, 2 bad arguments
    int cmdMonteCarlo(const std::vector<std::string>& tok);   // FR-118: Monte Carlo analysis  // FR-129: problems, -1 if not found
    int trainingLoss(Move m);  // FR-133: console training mode
    void cmdWhy(const std::vector<std::string>& tok);  // FR-132: console "why"
    void newEndgame(const std::string& material);  // FR-163: console "new endgame"
    void cmdHint(const std::vector<std::string>& tok);  // FR-112, FR-175: console "hint [1|2|3]"
    void cmdThreat();  // FR-171: the opponent's best move after a null move
    // FR-142 (ME-133), src/pgngame.cpp: append the console game to a PGN file / set up game n.
    bool saveGame(const std::string& file, Color engineColor, bool force, const std::string& result);
    bool loadGame(const std::string& file, int number);

   private:
    void registerOptions();
    void cmdUci();
    void cmdPosition(const std::vector<std::string>& tok);
    void cmdGo(const std::vector<std::string>& tok);
    void cmdSetOption(const std::string& line);
    void applyProfile(const std::string& file);
    void setStartupOption(const std::string& name, const std::string& value, bool hasValue);
    bool consoleCommand(const std::string& line);  // console mode (ME-10)

    // XBoard/CECP protocol (FR-110, SPEC EXT-23), src/xboard.cpp. Returns false on "quit".
    bool xboardCommand(const std::string& line);
    bool xboardCommandLocked(const std::string& line);
    // Starts the search for the engine's move (or analysis); with a ponder move (FR-141) a
    // ponder search on the position after that move.
    void xbThink(Move ponderMove = Move(Move::NO_MOVE));
    // Ends the running search before the input loop returns; abort: also one that would end by itself.
    void finishSearch(bool abort);
    void xbPonderLoop();           // FR-141: starts ponder searches requested by the move callback
    void xbStop(bool discard);     // stops a running search; discard: no "move" output
    void xbAfterPositionChange();  // restarts analysis or lets the engine move
    void xbFeatures();
    struct XBoardState {
        bool force = false;
        int engineSide = 1;        // 0 White, 1 Black, -1 none
        int mps = 0;               // moves per time control (0 = whole game)
        std::int64_t baseMs = 0, incMs = 0, moveTimeMs = 0;
        int depth = 0;             // "sd"
        std::int64_t timeMs = -1, otimMs = -1;  // engine's / opponent's clock ("time", "otim")
        bool post = true;
        bool analyze = false;
        std::atomic<bool> ponder{false};  // FR-141: "hard" / "easy"; the move callback reads it (ME-268)
        bool pondering = false;  // a ponder search on ponderMove runs
        Move ponderMove{Move::NO_MOVE};
    };
    // FR-141 (ME-132): ponder starter thread and its request
    std::thread xbPonderThread_;
    std::mutex xbCmdMutex_;    // one XBoard command or ponder start at a time
    std::mutex xbPonderMtx_;
    std::condition_variable xbPonderCv_;
    bool xbPonderReq_ = false, xbPonderQuit_ = false;
    Move xbPonderReqMove_{Move::NO_MOVE};
    std::size_t xbPonderReqHist_ = 0;
    // FR-141: draw offers and resignation (XBoard and console)
    std::vector<int> ownScores_;  // scores of SiCE's own game searches, oldest first
    int lastDrawOfferPly_ = -1000;
    bool drawOffered_ = false;    // SiCE offered a draw after its last move
    void recordOwnScore(int score) { ownScores_.push_back(score); }
    bool wantsResign() const;
    bool wantsDrawOffer();
    bool acceptsDraw() const;
    XBoardState xb_;
    bool xboardMode_ = false;
    std::atomic<bool> xbDiscard_{false};
    std::mutex xbMutex_;  // guards pos_ between the input thread and the search callback

    Position pos_;
    SearchManager search_;
    bool uciMode_ = false;
    bool pendingHash_ = false;
    std::uint64_t gameSeed_ = 0;

    // Effective strength (SPEC section 11). With UCI_LimitStrength the values follow UCI_Elo
    // (Rodent IV formulas); otherwise NpsLimit and EvalBlur come from their options.
    struct Strength {
        bool limited = false;
        int baseElo = 2800;    // UCI_Elo plus both adaptive offsets, before the scatter
        int elo = 2800;        // Elo after the random scatter of +-25, within 800 to 2800
        std::int64_t nps = 0;  // 0 = no limit
        int blur = 0;
        int bookDepth = 256;   // plies; 256 = unlimited
        int knowledge = 100;   // FR-121: percentage of the positional evaluation terms
        int moveError = 0, blunderError = 0, blunderPercent = 0;  // FR-121 root error window
    };
    Strength strength_;
    void updateStrength(bool report);
    // FR-169: more human errors when the own clock runs low (HumanErrors only).
    // ownTime is the clock as received: lim.time is at least 1 ms and may lack the online query time.
    void applyTimeTrouble(SearchSettings& s, const SearchLimits& lim, Color us, TimePoint ownTime, bool report) const;

    // FR-103 Adaptive Strength: Elo offset to UCI_Elo, changed after each of SiCE's own moves
    // from the score of its last search; reset by ucinewgame.
    int adaptiveOffset_ = 0;
    bool lastWasGameSearch_ = false;  // last search played a move in a game (not analysis)
    int lastSearchSide_ = 0;          // side to move of that search (0 white, 1 black)
    void adaptStrength();

    // FR-181 Adapt Between Games (SPEC EXT-90), src/gamelevel.cpp: Elo offset to UCI_Elo from the
    // results of earlier games, kept in StrengthFile. A result changes the next game, not this one.
    int levelOffset_ = 0;
    int levelGames_ = 0;        // games counted in the file
    bool levelCounted_ = false; // the result of this game is already in the file
    int levelMoves_ = 0;        // SiCE's own moves in this game
    int levelSide_ = -1;        // UCI: side SiCE plays (0 white, 1 black), -2 if it played both
    int levelMoveNo_ = 0;       // UCI: move number of the last counted own move
    bool levelPonder_ = false;  // UCI: the last search ponders and its move was not played
    int levelVerdict_ = 0;      // UCI: result as far as the last own search shows it (1 won, -1 lost)
    Position levelRoot_;        // UCI: root of the last own game search
    bool levelActive() const;
    void loadLevel();           // reads StrengthFile for this game
    void countGame(int result); // from SiCE's view: 1 won, 0 drawn, -1 lost
    void noteUciMove(bool ponder);  // before an own game move under UCI
    void noteUciSearch();           // judges the finished own game search
    void finishUciGame();           // UCI does not tell the result: it follows from the last search

    // Opening books (ME-16): GuideBookFile first, then MainBookFile (alias BookFile).
    PolyglotBook guideBook_, mainBook_;
    void openBook(PolyglotBook& book, const std::string& name, bool missingIsFine = false);
    bool loadingProfile_ = false;
    std::string activeProfile_;  // file of the profile in effect, empty without one (ME-216)

   public:
    // Book move for the current position, or NO_MOVE (OwnBook off, Chess960, beyond the book
    // depth of a limited strength, or no usable entry).
    Move bookMove() const;
    std::string bookOffReason() const;  // why bookMove() asks no book here, empty if it does
    void cmdBook() const;               // FR-164: console "book"
    std::vector<std::string> bookLines() const;  // FR-141: book moves of pos_ as "e2e4 45%"
    // Online book / online tablebase move (ME-54); true if "bestmove" was printed.
    bool onlineMove(const SearchLimits& lim);
    bool onlineBookOut_ = false;  // the online book had no move in this game
    // Opponent-dependent contempt (FR-100)
    int ratingAdvantage(bool* known = nullptr) const;
    int opponentContempt() const;
    void reportOpponent();
    bool ratingAdvSet_ = false;
    // Book learning (FR-63): loaded on first use and after BookLearnFile changes.
    BookLearning learning_;
    bool learnLoaded_ = false;
    bool learnPending_ = false;  // the last game search is not yet counted for learning_
    int learnSide_ = 0;          // side that played the last book move (0 white, 1 black)
    void countSearchForLearning(int side);
    // FR-120 position learning
    PositionLearning posLearning_;
    bool posLearnLoaded_ = false;
    Key posLearnRoot_ = 0;       // root of the last own game search
    int posLearnPrev_ = 0;       // score of the own game search before it
    bool posLearnHavePrev_ = false;
    void positionLearningBeforeSearch(bool gameSearch);
    void ensureLearning();
    // Personality sets from profiles/basic.ini (FR-56); empty without the file.
    PersonalitySets personalitySets_;
    void fillPersonalityList();

   public:
    const Strength& strength() const { return strength_; }
};

std::vector<std::string> tokenize(const std::string& s);
// The settings for a neutral answer: full strength, one line, no style, no human errors.
SearchSettings fullStrength(SearchSettings set);

}  // namespace sice
