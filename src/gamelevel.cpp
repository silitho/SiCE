// SiCE – layer 1: strength from game to game (FR-181, ME-248, SPEC EXT-90).
// With "Adapt Between Games" and UCI_LimitStrength every counted game moves the Elo of the next
// one: 50 weaker after a win of SiCE, 50 stronger after a loss, unchanged after a draw. The state
// lives in StrengthFile, one line "<UCI_Elo> <adapted Elo> <games>". It belongs to that UCI_Elo:
// another UCI_Elo starts again there.
#include <algorithm>
#include <fstream>
#include <string>

#include "options.h"
#include "output.h"
#include "uci.h"

namespace sice {

namespace {
constexpr int ELO_MIN = 800, ELO_MAX = 2800;
constexpr int STEP = 50;            // Elo per won or lost game
constexpr int UCI_DECIDED = 500;    // cp: the last own score decides the game from here on
constexpr int UCI_MIN_MOVES = 5;    // own moves, so that single positions are not taken for a game
}  // namespace

bool Engine::levelActive() const {
    // The options are missing while they are being registered.
    return options.find("StrengthFile") && options.getBool("Adapt Between Games") &&
           options.getBool("UCI_LimitStrength");
}

void Engine::loadLevel() {
    levelOffset_ = 0;
    levelGames_ = 0;
    if (!levelActive()) return;
    std::ifstream in(options.getString("StrengthFile"));
    int base = 0, elo = 0, games = 0;
    if (!(in >> base >> elo >> games) || games < 0 || base != options.getInt("UCI_Elo")) return;
    levelOffset_ = std::clamp(elo, ELO_MIN, ELO_MAX) - base;
    levelGames_ = games;
}

void Engine::countGame(int result) {
    if (levelCounted_ || !levelActive()) return;
    levelCounted_ = true;
    const int base = static_cast<int>(options.getInt("UCI_Elo"));
    const int next = std::clamp(base + levelOffset_ - STEP * result, ELO_MIN, ELO_MAX);
    const std::string file = options.getString("StrengthFile");
    const std::string prefix = xboardMode_ ? "# " : uciMode_ ? "info string " : "";
    std::ofstream out(file, std::ios::trunc);
    out << base << ' ' << next << ' ' << levelGames_ + 1 << '\n';
    out.close();
    if (!out) {
        out::line(prefix + "error: cannot write strength file: " + file);
        return;
    }
    out::line(prefix + "strength between games: SiCE " + (result > 0 ? "won" : result < 0 ? "lost" : "drew") +
              ", next game elo " + std::to_string(next) + " (UCI_Elo " + std::to_string(base) + ", games " +
              std::to_string(levelGames_ + 1) + ")");
}

void Engine::noteUciMove(bool ponder) {
    if (!levelActive() || options.getBool("UCI_AnalyseMode")) return;
    const int side = pos_.sideToMove() == Color::BLACK ? 1 : 0;
    if (levelSide_ == -1) levelSide_ = side;
    else if (levelSide_ != side) levelSide_ = -2;
    // A ponder search and the search that replaces it belong to the same move.
    if (pos_.fullmoveNumber() != levelMoveNo_) ++levelMoves_;
    levelMoveNo_ = pos_.fullmoveNumber();
    levelPonder_ = ponder;
    levelRoot_ = pos_;
}

void Engine::noteUciSearch() {
    if (!lastWasGameSearch_ || levelPonder_ || !levelActive() || options.getBool("UCI_AnalyseMode")) return;
    const auto& rm = search_.lastRootMoves();
    const Move played = search_.lastBestMove();
    const auto it = std::find_if(rm.begin(), rm.end(), [&](const RootMove& r) { return r.move == played; });
    if (it == rm.end() || it->score == -VALUE_INF || !levelRoot_.isLegal(played)) return;
    const int score = it->score - it->varietyBonus;
    levelVerdict_ = score >= UCI_DECIDED ? 1 : score <= -UCI_DECIDED ? -1 : 0;
    Position p = levelRoot_;
    p.makeMove(played);
    if (!p.hasLegalMove()) {
        levelVerdict_ = p.inCheck() ? 1 : 0;
    } else if (p.isFiftyMoveDraw() || p.isInsufficientMaterial() || p.isRepetition(2)) {
        levelVerdict_ = 0;
    } else {
        // A weak level overlooks mates: if the game ends here and the opponent could mate, they did.
        Movelist moves;
        p.legalMoves(moves);
        for (const Move m : moves) {
            p.makeMove(m);
            const bool mate = p.inCheck() && !p.hasLegalMove();
            p.unmakeMove(m);
            if (!mate) continue;
            levelVerdict_ = -1;
            break;
        }
    }
}

void Engine::finishUciGame() {
    noteUciSearch();
    // An undecided last score means a draw or an abandoned game: the strength stays as it is.
    if (levelVerdict_ != 0 && levelSide_ >= 0 && levelMoves_ >= UCI_MIN_MOVES) countGame(levelVerdict_);
}

}  // namespace sice
