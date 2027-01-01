// SiCE – console: save and load games as PGN (FR-142, ME-133, SPEC EXT-61).
// "savegame <file>" appends the game of the console to a PGN file, "loadgame <file> [n]" sets up
// game n of a PGN file with its moves (so "undo" steps back through it), "autosave <file>|off"
// appends every finished console game.
#include <ctime>
#include <filesystem>
#include <fstream>
#include <functional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "openings.h"
#include "options.h"
#include "output.h"
#include "uci.h"

namespace sice {

namespace {

const char* STANDARD_START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

// Reads games one at a time: headers and main-line SAN moves.
class GameReader : public chess::pgn::Visitor {
   public:
    struct Game {
        std::vector<std::pair<std::string, std::string>> headers;
        std::vector<std::string> moves;
    };
    explicit GameReader(std::function<void(const Game&)> onGame) : onGame_(std::move(onGame)) {}
    void startPgn() override { game_ = Game(); }
    void header(std::string_view key, std::string_view value) override {
        game_.headers.emplace_back(std::string(key), std::string(value));
    }
    void startMoves() override {}
    void move(std::string_view move, std::string_view) override { game_.moves.emplace_back(move); }
    void endPgn() override { onGame_(game_); }

   private:
    Game game_;
    std::function<void(const Game&)> onGame_;
};

std::string escapeTag(const std::string& s) {
    std::string r;
    for (char c : s) {
        if (c == '"' || c == '\\') r += '\\';
        r += c;
    }
    return r;
}

std::string today() {
    const std::time_t t = std::time(nullptr);
    std::tm tm{};
#ifdef _WIN32
    localtime_s(&tm, &t);
#else
    localtime_r(&t, &tm);
#endif
    char buf[16];
    std::strftime(buf, sizeof(buf), "%Y.%m.%d", &tm);
    return buf;
}

}  // namespace

// Result of the console game in PGN form ("1-0", "0-1", "1/2-1/2" or "*").
std::string pgnResult(const Position& pos) {
    if (!pos.hasLegalMove()) {
        if (pos.inCheck()) return pos.sideToMove() == Color::WHITE ? "0-1" : "1-0";
        return "1/2-1/2";
    }
    if (pos.isFiftyMoveDraw() || pos.isInsufficientMaterial() || pos.isRepetition(2)) return "1/2-1/2";
    return "*";
}

bool Engine::saveGame(const std::string& file, Color engineColor, bool force, const std::string& result) {
    // The start position is found by taking back every move of the game.
    Position start = pos_;
    const std::vector<Move> moves = pos_.history();
    for (auto it = moves.rbegin(); it != moves.rend(); ++it) start.unmakeMove(*it);
    const std::string startFen = start.fen();
    // "new 960" and "fen" start a Chess960 game without the option.
    const bool c960 = options.getBool("UCI_Chess960") || start.chess960();

    const std::string sice = std::string("SiCE ") + SICE_VERSION;
    const std::string white = force ? "?" : (engineColor == Color::WHITE ? sice : "Player");
    const std::string black = force ? "?" : (engineColor == Color::BLACK ? sice : "Player");
    std::string pgn;
    pgn += "[Event \"SiCE console game\"]\n[Site \"?\"]\n[Date \"" + today() + "\"]\n[Round \"-\"]\n";
    pgn += "[White \"" + escapeTag(white) + "\"]\n[Black \"" + escapeTag(black) + "\"]\n";
    pgn += "[Result \"" + result + "\"]\n";
    if (const Opening* o = openingOfGame(pos_))
        pgn += std::string("[ECO \"") + o->eco + "\"]\n[Opening \"" + escapeTag(o->name) + "\"]\n";
    // Only the file name: the folder is of no use to others who read the game (ME-216).
    const std::string profile = std::filesystem::path(activeProfile_).filename().string();
    if (!profile.empty()) pgn += "[SiCEProfile \"" + escapeTag(profile) + "\"]\n";
    if (options.getBool("UCI_LimitStrength")) pgn += "[SiCEElo \"" + std::to_string(options.getInt("UCI_Elo") + levelOffset_) + "\"]\n";
    if (c960) pgn += "[Variant \"Chess960\"]\n";
    if (c960 || startFen != STANDARD_START) pgn += "[SetUp \"1\"]\n[FEN \"" + startFen + "\"]\n";
    pgn += "\n";

    std::string text, line;
    auto add = [&](const std::string& tok) {
        if (!line.empty() && line.size() + 1 + tok.size() > 79) {
            text += line + "\n";
            line.clear();
        }
        if (!line.empty()) line += ' ';
        line += tok;
    };
    Position p = start;
    bool first = true;
    for (Move m : moves) {
        if (p.sideToMove() == Color::WHITE) add(std::to_string(p.fullmoveNumber()) + ".");
        else if (first) add(std::to_string(p.fullmoveNumber()) + "...");
        add(p.toSan(m));
        p.makeMove(m);
        first = false;
    }
    add(result);
    text += line + "\n";
    pgn += text + "\n";

    std::ofstream out(file, std::ios::app);
    out << pgn;
    out.close();
    if (!out) {
        out::line("Cannot write " + file);
        return false;
    }
    out::line("Game saved to " + file + " (" + std::to_string(moves.size()) + " plies, result " + result + ")");
    return true;
}

bool Engine::loadGame(const std::string& file, int number) {
    std::ifstream in(file);
    if (!in) {
        out::line("Cannot read " + file);
        return false;
    }
    int gameNo = 0;
    bool found = false, ok = false;
    Position loaded;
    std::size_t plies = 0;
    GameReader reader([&](const GameReader::Game& g) {
        if (++gameNo != number) return;
        found = true;
        std::string fen, variant;
        for (const auto& [k, v] : g.headers) {
            if (k == "FEN") fen = v;
            else if (k == "Variant") variant = toLower(v);
        }
        const bool c960 = variant == "chess960" || variant == "fischerandom";
        if (!variant.empty() && variant != "standard" && !c960) {
            out::line("Game " + std::to_string(number) + ": unsupported variant " + variant);
            return;
        }
        if (fen.empty()) loaded.setStartpos(c960);
        else if (!loaded.setFen(fen, c960 || Position::fenLooksLike960(fen))) {
            out::line("Game " + std::to_string(number) + ": invalid FEN");
            return;
        }
        for (const std::string& san : g.moves) {
            const Move m = loaded.parseMove(san);
            if (m == Move::NO_MOVE) {
                out::line("Game " + std::to_string(number) + ": illegal move " + san + " after " +
                          std::to_string(plies) + " plies; the game is loaded up to there");
                break;
            }
            loaded.makeMove(m);
            ++plies;
        }
        ok = true;
    });
    chess::pgn::StreamParser parser(in);
    parser.readGames(reader);
    if (!found) {
        out::line("Game " + std::to_string(number) + " not found in " + file + " (" + std::to_string(gameNo) + " games)");
        return false;
    }
    if (!ok) return false;
    pos_ = loaded;
    out::line("Loaded game " + std::to_string(number) + " from " + file + " (" + std::to_string(plies) +
              " plies); undo steps back through it");
    return true;
}

}  // namespace sice
