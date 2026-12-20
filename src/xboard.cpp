// SiCE – layer 1: XBoard/CECP protocol version 2 (FR-110, SPEC EXT-23).
// "xboard" as input switches to this protocol. The search and the options are the same as in
// UCI mode; only the commands and the output differ.
#include <algorithm>
#include <sstream>

#include "bitbase.h"
#include "options.h"
#include "output.h"
#include "tt.h"
#include "uci.h"

namespace sice {

namespace {

std::string lower(std::string s) {
    for (auto& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return s;
}

std::vector<std::string> split(const std::string& line) {
    std::istringstream is(line);
    std::vector<std::string> t;
    std::string w;
    while (is >> w) t.push_back(w);
    return t;
}

// Game end in XBoard notation, empty if the game goes on.
std::string xbResult(const Position& pos) {
    if (!pos.hasLegalMove()) {
        if (pos.inCheck()) return pos.sideToMove() == Color::WHITE ? "0-1 {Black mates}" : "1-0 {White mates}";
        return "1/2-1/2 {Stalemate}";
    }
    if (pos.isFiftyMoveDraw()) return "1/2-1/2 {50 move rule}";
    if (pos.isInsufficientMaterial()) return "1/2-1/2 {Insufficient material}";
    if (pos.isRepetition(2)) return "1/2-1/2 {Draw by repetition}";
    return {};
}

// Move text for XBoard: coordinates, castling in Chess960 as O-O / O-O-O.
std::string xbMove(const Position& pos, Move m) {
    if (pos.chess960() && m.typeOf() == Move::CASTLING) return m.to() > m.from() ? "O-O" : "O-O-O";
    return pos.toUci(m);
}

// "40 5 0", "40 0:30 0", "0 2 12": minutes or minutes:seconds, increment in seconds.
std::int64_t parseBase(const std::string& s) {
    const auto colon = s.find(':');
    if (colon == std::string::npos) return static_cast<std::int64_t>(std::stod(s) * 60000.0);
    return std::stoll(s.substr(0, colon)) * 60000 + std::stoll(s.substr(colon + 1)) * 1000;
}

}  // namespace

void Engine::xbFeatures() {
    std::string f = "feature ping=1 setboard=1 usermove=1 time=1 draw=0 sigint=0 sigterm=0 reuse=1 analyze=1 "
                    "colors=0 name=0 nps=0 debug=1 memory=1 smp=1 egt=\"syzygy\" exclude=0 pause=0 "
                    "variants=\"normal,fischerandom\" myname=\"SiCE " SICE_VERSION "\"";
    out::line(f);
    // UCI options as XBoard options; those with an XBoard command of their own are left out.
    for (const Option& o : options.all()) {
        if (o.hidden) continue;
        const std::string n = o.name;
        if (n == "Hash" || n == "Threads" || n == "SyzygyPath" || n == "Ponder" || n == "UCI_Chess960") continue;
        std::string spec;
        switch (o.type) {
            case OptionType::Spin:
                spec = n + " -spin " + o.defaultValue + " " + std::to_string(o.min) + " " + std::to_string(o.max);
                break;
            case OptionType::Check: spec = n + " -check " + std::string(o.defaultValue == "true" ? "1" : "0"); break;
            case OptionType::String: spec = n + " -string " + o.defaultValue; break;
            case OptionType::Button: spec = n + " -button"; break;
            case OptionType::Combo: {
                spec = n + " -combo";
                for (std::size_t i = 0; i < o.vars.size(); ++i)
                    spec += std::string(i ? " /// " : " ") + (o.vars[i] == o.defaultValue ? "*" : "") + o.vars[i];
                break;
            }
        }
        out::line("feature option=\"" + spec + "\"");
    }
    out::line("feature done=1");
}

void Engine::xbStop(bool discard) {
    if (!search_.searching()) return;
    xbDiscard_.store(discard);
    search_.stop();
    search_.wait();
    xbDiscard_.store(false);
}

void Engine::xbThink() {
    if (pendingHash_) {
        TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
        pendingHash_ = false;
    }
    SearchLimits lim;
    if (xb_.analyze) {
        lim.infinite = true;
    } else {
        if (!xbResult(pos_).empty()) return;
        // Book move first (BOK-02), as in UCI mode.
        const Move bm = bookMove();
        if (bm != Move::NO_MOVE) {
            std::lock_guard<std::mutex> lk(xbMutex_);
            const std::string text = "move " + xbMove(pos_, bm);
            pos_.makeMove(bm);
            out::line(text);
            const std::string r = xbResult(pos_);
            if (!r.empty()) out::line(r);
            return;
        }
        const int us = pos_.sideToMove() == Color::BLACK ? 1 : 0;
        if (xb_.depth > 0) lim.depth = std::min(xb_.depth, MAX_PLY - 1);
        if (xb_.moveTimeMs > 0) {
            lim.movetime = xb_.moveTimeMs;
        } else if (xb_.timeMs >= 0) {
            lim.time[us] = std::max<std::int64_t>(1, xb_.timeMs);
            lim.time[us ^ 1] = std::max<std::int64_t>(1, xb_.otimMs >= 0 ? xb_.otimMs : xb_.timeMs);
            lim.inc[0] = lim.inc[1] = xb_.incMs;
            if (xb_.mps > 0) lim.movestogo = xb_.mps - (pos_.fullmoveNumber() - 1) % xb_.mps;
            lim.clockGiven = true;
        } else if (xb_.depth == 0) {
            lim.movetime = 5000;  // no time information at all
        }
    }
    if (options.getBool("Bitbases")) bitbase::prepare(pos_);
    search_.setXboard(true, xb_.post);
    const bool analysis = xb_.analyze;
    search_.start(pos_, lim, currentSettings(), [this, analysis](Move best, Move) {
        if (analysis || xbDiscard_.load() || best == Move::NO_MOVE) return;
        // The position is updated before "move" is sent: the GUI may answer at once.
        std::lock_guard<std::mutex> lk(xbMutex_);
        const std::string text = "move " + xbMove(pos_, best);
        pos_.makeMove(best);
        out::line(text);
        const std::string r = xbResult(pos_);
        if (!r.empty()) out::line(r);
    });
}

void Engine::xbAfterPositionChange() {
    if (xb_.analyze) {
        xbStop(true);
        xbThink();
        return;
    }
    const int stm = pos_.sideToMove() == Color::BLACK ? 1 : 0;
    if (!xb_.force && xb_.engineSide == stm && !search_.searching()) xbThink();
}

bool Engine::xboardCommand(const std::string& line) {
    const auto tok = split(line);
    if (tok.empty()) return true;
    const std::string cmd = lower(tok[0]);
    auto arg = [&](std::size_t i) { return i < tok.size() ? tok[i] : std::string(); };
    auto rest = [&](std::size_t from) {
        std::size_t p = 0;
        for (std::size_t i = 0; i < from && p != std::string::npos; ++i) {
            p = line.find_first_not_of(" \t", p);
            p = line.find_first_of(" \t", p);
        }
        if (p == std::string::npos) return std::string();
        p = line.find_first_not_of(" \t", p);
        return p == std::string::npos ? std::string() : line.substr(p);
    };
    auto toInt = [](const std::string& s, std::int64_t def) {
        try {
            return static_cast<std::int64_t>(std::stoll(s));
        } catch (...) {
            return def;
        }
    };

    if (cmd == "quit") {
        xbStop(true);
        return false;
    }
    if (cmd == "xboard" || cmd == "accepted" || cmd == "rejected" || cmd == "computer" || cmd == "name" ||
        cmd == "rating" || cmd == "random" || cmd == "ics" || cmd == "hard" || cmd == "easy" || cmd == "draw" ||
        cmd == "." || cmd == "bk" || cmd == "hint" || cmd == "nps")
        return true;
    if (cmd == "protover") {
        xbFeatures();
        return true;
    }
    if (cmd == "ping") {
        out::line("pong " + arg(1));
        return true;
    }
    if (cmd == "new") {
        xbStop(true);
        std::lock_guard<std::mutex> lk(xbMutex_);
        pos_.setStartpos(options.getBool("UCI_Chess960"));
        xb_.force = false;
        xb_.engineSide = 1;
        xb_.depth = 0;
        xb_.timeMs = xb_.otimMs = -1;
        if (!options.getBool("Never Clear Hash")) TT.clear();
        search_.clear();
        newGame();
        return true;
    }
    if (cmd == "variant") {
        xbStop(true);
        const bool frc = lower(arg(1)) == "fischerandom";
        options.set("UCI_Chess960", frc ? "true" : "false");
        std::lock_guard<std::mutex> lk(xbMutex_);
        pos_.setStartpos(frc);
        return true;
    }
    if (cmd == "force") {
        xbStop(true);
        xb_.force = true;
        return true;
    }
    if (cmd == "result") {
        xbStop(true);
        xb_.force = true;
        return true;
    }
    if (cmd == "go") {
        xbStop(true);
        xb_.force = false;
        xb_.engineSide = pos_.sideToMove() == Color::BLACK ? 1 : 0;
        xbThink();
        return true;
    }
    if (cmd == "playother") {
        xbStop(true);
        xb_.force = false;
        xb_.engineSide = pos_.sideToMove() == Color::BLACK ? 0 : 1;
        return true;
    }
    if (cmd == "?") {
        if (!xb_.analyze) search_.stop();  // move now; the callback prints the move
        return true;
    }
    if (cmd == "level" && tok.size() >= 4) {
        try {
            xb_.mps = static_cast<int>(std::stoi(tok[1]));
            xb_.baseMs = parseBase(tok[2]);
            xb_.incMs = static_cast<std::int64_t>(std::stod(tok[3]) * 1000.0);
            xb_.moveTimeMs = 0;
        } catch (...) {
            out::line("Error (bad level): " + line);
        }
        return true;
    }
    if (cmd == "st") {
        try {
            xb_.moveTimeMs = static_cast<std::int64_t>(std::stod(arg(1)) * 1000.0);
        } catch (...) {
            out::line("Error (bad st): " + line);
        }
        return true;
    }
    if (cmd == "sd") {
        xb_.depth = static_cast<int>(std::max<std::int64_t>(0, toInt(arg(1), 0)));
        return true;
    }
    if (cmd == "time") {
        xb_.timeMs = toInt(arg(1), 0) * 10;
        return true;
    }
    if (cmd == "otim") {
        xb_.otimMs = toInt(arg(1), 0) * 10;
        return true;
    }
    if (cmd == "post" || cmd == "nopost") {
        xb_.post = cmd == "post";
        search_.setXboard(true, xb_.post);
        return true;
    }
    if (cmd == "memory") {
        options.set("Hash", std::to_string(std::max<std::int64_t>(1, toInt(arg(1), 64))));
        return true;
    }
    if (cmd == "cores") {
        options.set("Threads", std::to_string(std::max<std::int64_t>(1, toInt(arg(1), 1))));
        return true;
    }
    if (cmd == "egtpath") {
        if (lower(arg(1)) == "syzygy") options.set("SyzygyPath", rest(2));
        return true;
    }
    if (cmd == "option") {
        const std::string v = rest(1);
        const auto eq = v.find('=');
        if (eq == std::string::npos) cmdSetOption("setoption name " + v);
        else cmdSetOption("setoption name " + v.substr(0, eq) + " value " + v.substr(eq + 1));
        return true;
    }
    if (cmd == "setboard") {
        xbStop(true);
        const std::string fen = rest(1);
        Position p;
        if (!p.setFen(fen, options.getBool("UCI_Chess960") || Position::fenLooksLike960(fen))) {
            out::line("tellusererror Illegal position");
            return true;
        }
        {
            std::lock_guard<std::mutex> lk(xbMutex_);
            pos_ = p;
        }
        if (xb_.analyze) xbThink();
        return true;
    }
    if (cmd == "undo" || cmd == "remove") {
        xbStop(true);
        {
            std::lock_guard<std::mutex> lk(xbMutex_);
            for (int i = 0; i < (cmd == "remove" ? 2 : 1) && !pos_.history().empty(); ++i)
                pos_.unmakeMove(pos_.history().back());
        }
        if (xb_.analyze) xbAfterPositionChange();
        return true;
    }
    if (cmd == "analyze") {
        xbStop(true);
        xb_.analyze = true;
        xbThink();
        return true;
    }
    if (cmd == "exit") {
        xbStop(true);
        xb_.analyze = false;
        return true;
    }
    if (cmd == "usermove" || (tok.size() == 1 && pos_.parseMove(tok[0]) != Move::NO_MOVE)) {
        const std::string mv = cmd == "usermove" ? arg(1) : tok[0];
        if (search_.searching() && !xb_.analyze) {
            out::line("Error (engine is thinking): " + line);
            return true;
        }
        const Move m = pos_.parseMove(mv);
        if (m == Move::NO_MOVE) {
            out::line("Illegal move: " + mv);
            return true;
        }
        if (xb_.analyze) xbStop(true);
        {
            std::lock_guard<std::mutex> lk(xbMutex_);
            pos_.makeMove(m);
        }
        xbAfterPositionChange();
        return true;
    }
    out::line("Error (unknown command): " + cmd);
    return true;
}

}  // namespace sice
