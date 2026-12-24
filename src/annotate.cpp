// SiCE – tools: PGN annotation (FR-112, SPEC EXT-25). Searches every main-line move of the
// games in a PGN file and writes them with evaluations, marks and better lines.
// Puzzle export (FR-162, SPEC EXT-80): writes the positions with a single good move as EPD.
#include <algorithm>
#include <array>
#include <cctype>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <functional>
#include <map>
#include <set>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "openings.h"
#include "options.h"
#include "output.h"
#include "tt.h"
#include "uci.h"

namespace sice {

namespace {

constexpr std::size_t MAX_BEST_LINE = 8;  // plies of the better line in a variation
constexpr int LOSS_SCORE_CAP = 1000;      // cp: scores beyond +-10 pawns count as equal for the average loss
// FR-170: estimated performance of a player, calibrated with rated Lichess games (SPEC EXT-25).
constexpr int PERF_MIN_GAMES = 10;         // fewer games say too little
constexpr int PERF_MIN_PLIES = 20;         // shorter games do not count
constexpr double PERF_BASE = 5030.0;       // Elo at a loss of 0 cp
constexpr double PERF_SLOPE = 840.0;       // Elo per unit of ln(average loss + 1)
constexpr int PERF_MIN = 800, PERF_MAX = 2400;  // range of the calibration
constexpr int PERF_ERROR = 270;            // Elo, standard error with 10 games
constexpr int PERF_ERROR_MANY = 230;       // Elo, standard error from PERF_MANY_GAMES games on
constexpr int PERF_MANY_GAMES = 20;
constexpr int PUZZLE_WON = 300;           // cp: no puzzle if the second-best move still wins like this
constexpr int PUZZLE_LOST = -100;         // cp: no puzzle if even the best move leaves less than this

// FR-170: what the summary at the end of a game says about one side.
struct SideStats {
    int moves = 0;
    std::int64_t loss = 0;  // cp, sum over all moves
    int mistakes = 0;       // marked "?"
    int blunders = 0;       // marked "??"

    void add(int bestScore, int playedScore) {
        const int best = std::clamp(bestScore, -LOSS_SCORE_CAP, LOSS_SCORE_CAP);
        const int played = std::clamp(playedScore, -LOSS_SCORE_CAP, LOSS_SCORE_CAP);
        loss += std::max(0, best - played);
        ++moves;
    }
    std::string text() const {
        if (moves == 0) return "no moves";
        return "avg loss " + std::to_string((loss + moves / 2) / moves) + " cp, " + std::to_string(mistakes) + " ?, " +
               std::to_string(blunders) + " ??";
    }
};

// ME-355: the phases of a game, by the position before the move. A game never goes back a phase.
enum Phase { OPENING, MIDDLEGAME, ENDGAME, PHASE_NB };
constexpr const char* PHASE_NAME[PHASE_NB] = {"opening", "middlegame", "endgame"};
constexpr int PHASE_MIDDLEGAME_PIECES = 10;  // queens, rooks, bishops and knights of both sides
constexpr int PHASE_ENDGAME_PIECES = 6;
constexpr int PHASE_BACK_RANK = 4;           // fewer own pieces on the back rank: middlegame
using PhaseStats = std::array<SideStats, PHASE_NB>;

Phase phaseOf(const Position& p) {
    const int pieces = (p.pieces(PieceType::QUEEN) | p.pieces(PieceType::ROOK) | p.pieces(PieceType::BISHOP) |
                        p.pieces(PieceType::KNIGHT)).count();
    if (pieces <= PHASE_ENDGAME_PIECES) return ENDGAME;
    const bool developed = (p.us(Color::WHITE) & Bitboard(0xFFULL)).count() < PHASE_BACK_RANK ||
                           (p.us(Color::BLACK) & Bitboard(0xFFULL << 56)).count() < PHASE_BACK_RANK;
    return pieces <= PHASE_MIDDLEGAME_PIECES || developed ? MIDDLEGAME : OPENING;
}

// ME-355: thinking times of one side from the clock times of the PGN.
struct TimeStats {
    std::int64_t goodMs = 0, markedMs = 0, longestMs = -1;
    int good = 0, marked = 0;
    std::string longestMove;

    static std::string seconds(std::int64_t ms) {
        const std::int64_t tenths = (ms + 50) / 100;
        return std::to_string(tenths / 10) + "." + std::to_string(tenths % 10) + " s";
    }
    void add(std::int64_t ms, bool isMarked, const std::string& move) {
        (isMarked ? markedMs : goodMs) += ms;
        ++(isMarked ? marked : good);
        if (ms > longestMs) longestMs = ms, longestMove = move;
    }
    bool empty() const { return longestMs < 0; }
    std::string text() const {
        if (empty()) return "no times";
        return "good moves " + (good ? seconds((goodMs + good / 2) / good) : "-") + ", marked moves " +
               (marked ? seconds((markedMs + marked / 2) / marked) : "-") + ", longest " + seconds(longestMs) + " (" +
               longestMove + ")";
    }
};

// The clock time in a PGN comment, "[%clk 0:04:58.3]", in ms; -1 without one.
std::int64_t clockOf(const std::string& comment) {
    const std::size_t at = comment.rfind("[%clk");
    if (at == std::string::npos) return -1;
    int h = 0, m = 0;
    double s = 0;
    if (std::sscanf(comment.c_str() + at, "[%%clk %d:%d:%lf", &h, &m, &s) != 3) return -1;
    if (h < 0 || h > 999 || m < 0 || m > 59 || !(s >= 0 && s < 60)) return -1;
    return (h * 60 + m) * 60000LL + std::llround(s * 1000);
}

// Increment per move of a TimeControl tag ("300+3", "40/5400+30:1800+30") in ms, 0 without one.
std::int64_t incrementOf(const std::string& timeControl) {
    const std::string first = timeControl.substr(0, timeControl.find(':'));
    const std::size_t plus = first.find('+');
    double inc = 0;
    if (plus == std::string::npos || std::sscanf(first.c_str() + plus + 1, "%lf", &inc) != 1) return 0;
    return inc > 0 && inc < 86400 ? std::llround(inc * 1000) : 0;
}

// FR-170: the games of one player of the file, for the estimated performance over several games.
struct PlayerStats {
    int games = 0;
    std::int64_t moves = 0;
    std::int64_t loss = 0;   // cp
    PhaseStats phases;       // ME-355

    void add(const SideStats& s, const PhaseStats& ph) {
        ++games;
        for (int i = 0; i < PHASE_NB; ++i) {
            phases[i].moves += ph[i].moves;
            phases[i].loss += ph[i].loss;
        }
        moves += s.moves;
        loss += s.loss;
    }
    std::string phaseText() const {
        std::string s = "games " + std::to_string(games);
        for (int i = 0; i < PHASE_NB; ++i) {
            const SideStats& p = phases[i];
            s += std::string(i ? ", " : " ") + PHASE_NAME[i] +
                 (p.moves ? " avg loss " + std::to_string((p.loss + p.moves / 2) / p.moves) + " cp" : " no moves");
        }
        return s;
    }
    // The rating falls with the logarithm of the average loss. The search time hardly matters.
    int elo() const {
        const double avgLoss = static_cast<double>(loss) / static_cast<double>(std::max<std::int64_t>(1, moves));
        return static_cast<int>(std::lround((PERF_BASE - PERF_SLOPE * std::log(avgLoss + 1.0)) / 50.0)) * 50;
    }
    std::string text() const {
        const int e = elo();
        std::string s = "games " + std::to_string(games) + " avg loss " + std::to_string((loss + moves / 2) / moves) +
                        " cp, performance ";
        if (e < PERF_MIN) return s + "below " + std::to_string(PERF_MIN) + " Elo";
        if (e > PERF_MAX) return s + "above " + std::to_string(PERF_MAX) + " Elo";
        return s + "about " + std::to_string(e) + " Elo (+-" +
               std::to_string(games >= PERF_MANY_GAMES ? PERF_ERROR_MANY : PERF_ERROR) + ")";
    }
};

// Score from White's view as text with the depth: "+0.35/12"; mates without depth: "-#3".
std::string whiteScore(int v, Color stm, int depth) {
    const std::string s = formatScore(stm == Color::WHITE ? v : -v);
    return std::abs(v) >= VALUE_MATE_IN_MAX_PLY ? s : s + "/" + std::to_string(depth);
}

int scoreOf(const RootMove& rm) {
    return std::abs(rm.score) < VALUE_TB_WIN_IN_MAX_PLY ? rm.score - rm.varietyBonus : rm.score;
}

// Collects one game at a time: headers in file order, main-line SAN moves, result.
class GameCollector : public chess::pgn::Visitor {
   public:
    struct Game {
        std::vector<std::pair<std::string, std::string>> headers;
        std::vector<std::string> moves;
        std::vector<std::int64_t> clocks;  // per move: clock time after it in ms, -1 = none
    };
    explicit GameCollector(std::function<void(const Game&)> onGame) : onGame_(std::move(onGame)) {}
    void startPgn() override { game_ = Game(); }
    void header(std::string_view key, std::string_view value) override {
        game_.headers.emplace_back(std::string(key), std::string(value));
    }
    void startMoves() override {}
    void move(std::string_view move, std::string_view comment) override {
        game_.moves.emplace_back(move);
        game_.clocks.push_back(clockOf(std::string(comment)));
    }
    void endPgn() override { onGame_(game_); }

   private:
    Game game_;
    std::function<void(const Game&)> onGame_;
};

// Appends move-text tokens and wraps lines at 79 characters.
class MoveText {
   public:
    void add(const std::string& tok) {
        if (!line_.empty() && line_.size() + 1 + tok.size() > 79) {
            text_ += line_ + "\n";
            line_.clear();
        }
        if (!line_.empty()) line_ += ' ';
        line_ += tok;
    }
    std::string finish() {
        if (!line_.empty()) text_ += line_ + "\n";
        return text_;
    }

   private:
    std::string text_, line_;
};

std::string escapeHeader(const std::string& s) {
    std::string r;
    for (char c : s) {
        if (c == '"' || c == '\\') r += '\\';
        r += c;
    }
    return r;
}

// Move number prefix: "12." for White, "12..." for Black when needed.
std::string number(const Position& p, bool forceBlack) {
    const int n = p.fullmoveNumber();
    if (p.sideToMove() == Color::WHITE) return std::to_string(n) + ".";
    return forceBlack ? std::to_string(n) + "..." : std::string();
}

// Sets up the start position of a game. False for an unsupported variant or an invalid FEN.
bool setUpGame(const GameCollector::Game& g, Position& pos) {
    std::string fen, variant;
    for (const auto& [k, v] : g.headers) {
        if (k == "FEN") fen = v;
        else if (k == "Variant") variant = toLower(v);
    }
    const bool c960 = variant == "chess960" || variant == "fischerandom";
    if (!variant.empty() && variant != "standard" && !c960) return false;
    if (fen.empty()) {
        pos.setStartpos(c960);
        return true;
    }
    return pos.setFen(fen, c960 || Position::fenLooksLike960(fen));
}

// A game from the normal start position: only such games count for the estimated performance.
bool isNormalGame(const GameCollector::Game& g) {
    for (const auto& [k, v] : g.headers)
        if (k == "FEN" || (k == "Variant" && toLower(v) != "standard")) return false;
    return true;
}

// Reads "[time <ms>] [margin <cp>]" from the fourth token on. False for invalid arguments.
bool parseTimeAndMargin(const std::vector<std::string>& tok, std::int64_t& ms, int& margin) {
    if (tok.size() < 3 || tok.size() % 2 == 0) return false;
    for (std::size_t i = 3; i + 1 < tok.size(); i += 2) {
        const std::string key = toLower(tok[i]);
        const std::string& val = tok[i + 1];
        std::int64_t v = 0;
        if (key == "time" && parseClamped(val, 1, 3600000, v)) ms = v;
        else if (key == "margin" && parseClamped(val, 1, 10000, v)) margin = static_cast<int>(v);
        else return false;
    }
    return true;
}

// The four position fields of a FEN, as used by EPD.
std::string epdPosition(const Position& p) {
    const std::string fen = p.fen();
    std::size_t end = 0;
    for (int i = 0; i < 4; ++i) end = fen.find(' ', end + 1);
    return fen.substr(0, end);
}

// EPD "id" of a puzzle: players, date and move number. Quotes and semicolons would end the operation.
std::string puzzleId(const GameCollector::Game& g, const Position& p) {
    std::string white = "?", black = "?", date;
    for (const auto& [k, v] : g.headers) {
        if (k == "White") white = v;
        else if (k == "Black") black = v;
        else if (k == "Date") date = v;
    }
    std::string id = white + " - " + black + (date.empty() ? "" : ", " + date) + ", move " + number(p, true);
    while (id.back() == '.') id.pop_back();
    if (p.sideToMove() == Color::BLACK) id += "...";
    std::replace(id.begin(), id.end(), '"', '\'');
    std::replace(id.begin(), id.end(), ';', ',');
    return id;
}

}  // namespace

// FR-112, FR-170, SPEC EXT-25: "annotate <pgn> <out> [time <ms>] [margin <cp>]".
int Engine::cmdAnnotate(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: annotate <pgn> <out> [time <ms>] [margin <cp>]";
    std::int64_t ms = 1000;
    int margin = 50;
    if (!parseTimeAndMargin(tok, ms, margin)) {
        out::line(usage);
        return 2;
    }
    std::ifstream in(tok[1], std::ios::binary);
    if (!in) {
        out::line("info string error: annotate: cannot read " + tok[1]);
        return 1;
    }
    std::ofstream outFile(tok[2], std::ios::binary | std::ios::trunc);
    if (!outFile) {
        out::line("info string error: annotate: cannot write " + tok[2]);
        return 1;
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
    const SearchSettings full = fullStrength(set);
    // A weakened SiCE misjudges the moves: no estimated performance then.
    const bool fullPower = set.npsLimit == full.npsLimit && set.evalBlur == full.evalBlur &&
                           set.searchSkill == SearchSettings().searchSkill && set.maxDepth == full.maxDepth &&
                           set.skillLevel == full.skillLevel && set.knowledge == full.knowledge &&
                           set.moveError == full.moveError && set.blunderError == full.blunderError && !set.useMcts;
    std::map<std::string, PlayerStats> players;

    const auto t0 = std::chrono::steady_clock::now();
    int gameNo = 0, annotated = 0, totalMistakes = 0;
    auto search = [&](const Position& p, const std::vector<Move>& only) {
        SearchLimits lim;
        lim.movetime = ms;
        lim.searchmoves = only;
        search_.start(p, lim, set);
        search_.wait();
    };

    GameCollector collector([&](const GameCollector::Game& g) {
        ++gameNo;
        std::string result = "*";
        for (const auto& [k, v] : g.headers)
            if (k == "Result") result = v;
        Position pos;
        if (!setUpGame(g, pos)) {
            out::line("info string error: annotate: game " + std::to_string(gameNo) +
                      ": unsupported variant or invalid FEN, skipped");
            return;
        }
        TT.clear();
        search_.clear();

        MoveText text;
        bool needNumber = true;
        int plies = 0, mistakes = 0;
        SideStats white, black;
        PhaseStats whitePhases, blackPhases;
        int phase = OPENING;
        TimeStats whiteTime, blackTime;
        std::int64_t lastClock[2] = {-1, -1}, increment = 0;
        for (const auto& [k, v] : g.headers)
            if (k == "TimeControl") increment = incrementOf(v);
        const Opening* opening = openingAt(pos);
        std::string stopNote;
        for (const std::string& san : g.moves) {
            const Move played = pos.parseSan(san);
            if (played == Move::NO_MOVE) {
                stopNote = "illegal move " + san;
                break;
            }
            search(pos, {});
            const auto rmsBest = search_.lastRootMoves();
            const int depthBest = search_.lastDepth();
            const Color stm = pos.sideToMove();
            std::string numberText = number(pos, needNumber);
            std::string moveTok = pos.toSan(played);
            if (rmsBest.empty()) break;
            const RootMove& best = rmsBest[0];
            int playedScore = scoreOf(best), playedDepth = depthBest;
            if (best.move != played) {
                search(pos, {played});
                const auto& rmsPlayed = search_.lastRootMoves();
                if (!rmsPlayed.empty()) {
                    playedScore = scoreOf(rmsPlayed[0]);
                    playedDepth = search_.lastDepth();
                }
            }
            const int loss = scoreOf(best) - playedScore;
            SideStats& side = stm == Color::WHITE ? white : black;
            side.add(scoreOf(best), playedScore);
            phase = std::max<int>(phase, phaseOf(pos));
            SideStats& sidePhase = (stm == Color::WHITE ? whitePhases : blackPhases)[phase];
            sidePhase.add(scoreOf(best), playedScore);
            std::string nag;
            if (best.move != played && loss >= margin) {
                const bool blunder = loss >= 3 * margin;
                nag = blunder ? "$4" : "$2";
                ++(blunder ? side.blunders : side.mistakes);
                ++(blunder ? sidePhase.blunders : sidePhase.mistakes);
                ++mistakes;
            }
            if (!numberText.empty()) text.add(numberText);
            text.add(moveTok);
            if (!nag.empty()) text.add(nag);
            text.add("{" + whiteScore(playedScore, stm, playedDepth) + "}");
            if (!nag.empty()) {
                // The better line, numbered from the position before the played move.
                Position v = pos;
                bool first = true;
                std::size_t n = 0;
                for (Move m : best.pv) {
                    if (n++ >= MAX_BEST_LINE || !v.isLegal(m)) break;
                    const std::string num = number(v, first);
                    const std::string s = v.toSan(m);
                    text.add((first ? "(" : "") + (num.empty() ? s : num + " " + s));
                    v.makeMove(m);
                    first = false;
                }
                text.add("{" + whiteScore(scoreOf(best), stm, depthBest) + "})");
            }
            // Thinking time: the clock after the side's previous move, plus the increment, minus the
            // clock after this move. Negative after a time control: more time was added, unknown.
            std::int64_t& before = lastClock[stm == Color::WHITE ? 0 : 1];
            const std::int64_t after = g.clocks[static_cast<std::size_t>(plies)];
            if (before >= 0 && after >= 0 && before + increment >= after)
                (stm == Color::WHITE ? whiteTime : blackTime)
                    .add(before + increment - after, !nag.empty(), number(pos, true) + " " + moveTok);
            before = after;
            pos.makeMove(played);
            if (const Opening* o = openingAt(pos)) opening = o;
            needNumber = true;  // after a comment Black's move needs its number again
            ++plies;
        }
        if (!stopNote.empty()) text.add("{" + stopNote + "}");
        // ME-355: one line per phase of the game and one for the thinking times.
        std::vector<std::string> details;
        for (int i = 0; i < PHASE_NB; ++i)
            if (whitePhases[i].moves + blackPhases[i].moves > 0)
                details.push_back(std::string("Phase ") + PHASE_NAME[i] + ": White: " + whitePhases[i].text() +
                                  " | Black: " + blackPhases[i].text());
        if (!whiteTime.empty() || !blackTime.empty())
            details.push_back("Time: White: " + whiteTime.text() + " | Black: " + blackTime.text());
        for (const std::string& d : details) text.add("{" + d + "}");
        const std::string summary = "White: " + white.text() + " | Black: " + black.text();
        if (plies > 0) text.add("{" + summary + "}");
        text.add(result);
        // Tags of the file are kept; ECO and Opening are only added where they are missing (ME-357).
        std::string header;
        bool hasEco = false, hasOpening = false;
        for (const auto& [k, v] : g.headers) {
            const bool isEco = k == "ECO", isOpening = k == "Opening";
            if (k == "Annotator" || (opening && (isEco || isOpening) && (v.empty() || v[0] == '?'))) continue;
            hasEco |= isEco;
            hasOpening |= isOpening;
            header += "[" + k + " \"" + escapeHeader(v) + "\"]\n";
        }
        if (opening && !hasEco) header += std::string("[ECO \"") + opening->eco + "\"]\n";
        if (opening && !hasOpening) header += "[Opening \"" + escapeHeader(opening->name) + "\"]\n";
        header += std::string("[Annotator \"SiCE ") + SICE_VERSION + "\"]\n\n";
        outFile << header << text.finish() << "\n";
        ++annotated;
        totalMistakes += mistakes;
        out::line("info string annotate: game " + std::to_string(gameNo) + " plies " + std::to_string(plies) +
                  " marked " + std::to_string(mistakes) + (stopNote.empty() ? "" : " (" + stopNote + ")"));
        const std::string info = "info string annotate: game " + std::to_string(gameNo) + " ";
        if (opening) out::line(info + "ECO " + opening->text());
        for (const std::string& d : details) out::line(info + d);
        if (plies > 0) out::line(info + summary);
        if (fullPower && plies >= PERF_MIN_PLIES && isNormalGame(g)) {
            for (const auto& [k, v] : g.headers) {
                if (v.empty() || v[0] == '?') continue;
                if (k == "White") players[v].add(white, whitePhases);
                else if (k == "Black") players[v].add(black, blackPhases);
            }
        }
    });

    search_.setSilent(true);
    chess::pgn::StreamParser parser(in);
    parser.readGames(collector);
    search_.setSilent(false);
    outFile.close();
    const auto sec = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - t0).count();
    if (annotated == 0) {
        out::line("info string error: annotate: no usable game in " + tok[1]);
        return 1;
    }
    if (!outFile) {
        out::line("info string error: annotate: cannot write " + tok[2]);
        return 1;
    }
    for (const auto& [name, stats] : players)
        if (stats.games >= PERF_MIN_GAMES) out::line("info string annotate: phases " + name + " " + stats.phaseText());
    for (const auto& [name, stats] : players)
        if (stats.games >= PERF_MIN_GAMES) out::line("info string annotate: player " + name + " " + stats.text());
    out::line("info string annotate: wrote " + tok[2] + " games " + std::to_string(annotated) + " marked " +
              std::to_string(totalMistakes) + " time " + std::to_string(sec) + " ms");
    return 0;
}

// FR-162, SPEC EXT-80: "puzzles <pgn> <out> [time <ms>] [margin <cp>]". Finds the turning points
// of the games, where a mistake was just made or is about to be made, and writes those with a
// single good move as EPD with "bm".
int Engine::cmdPuzzles(const std::vector<std::string>& tok) {
    std::int64_t ms = 1000;
    int margin = 200;
    if (!parseTimeAndMargin(tok, ms, margin)) {
        out::line("info string error: usage: puzzles <pgn> <out> [time <ms>] [margin <cp>]");
        return 2;
    }
    std::ifstream in(tok[1], std::ios::binary);
    if (!in) {
        out::line("info string error: puzzles: cannot read " + tok[1]);
        return 1;
    }
    std::ofstream outFile(tok[2], std::ios::binary | std::ios::trunc);
    if (!outFile) {
        out::line("info string error: puzzles: cannot write " + tok[2]);
        return 1;
    }
    if (search_.searching()) {
        search_.stop();
        search_.wait();
    }
    if (pendingHash_) {
        TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
        pendingHash_ = false;
    }
    SearchSettings set = fullStrength(currentSettings());
    set.useMcts = false;

    const auto t0 = std::chrono::steady_clock::now();
    int gameNo = 0, usedGames = 0, total = 0;
    std::set<std::string> written;  // the same position can occur in several games
    auto search = [&](const Position& p, const std::vector<Move>& only) {
        SearchLimits lim;
        lim.movetime = ms;
        lim.searchmoves = only;
        search_.start(p, lim, set);
        search_.wait();
        return search_.lastRootMoves();
    };
    auto capped = [](const RootMove& rm) { return std::clamp(scoreOf(rm), -LOSS_SCORE_CAP, LOSS_SCORE_CAP); };

    GameCollector collector([&](const GameCollector::Game& g) {
        ++gameNo;
        Position pos;
        if (!setUpGame(g, pos)) {
            out::line("info string error: puzzles: game " + std::to_string(gameNo) +
                      ": unsupported variant or invalid FEN, skipped");
            return;
        }
        TT.clear();
        search_.clear();
        int plies = 0, found = 0;
        std::string stopNote;
        int before = 0;                    // best score before the last move, from its player's view
        bool haveBefore = false;
        Move last(Move::NO_MOVE);          // the last move of the game
        bool lastCaptured = false;
        // The position after the last move counts as well: the answer to a final mistake.
        for (std::size_t i = 0; i <= g.moves.size() && pos.hasLegalMove(); ++i) {
            Move played(Move::NO_MOVE);
            if (i < g.moves.size()) {
                played = pos.parseSan(g.moves[i]);
                if (played == Move::NO_MOVE) stopNote = "illegal move " + g.moves[i];  // the game ends here
            }
            // Searched as "epd" will see it: without the earlier moves of the game.
            const std::string epd = epdPosition(pos);
            Position p;
            p.setFen(epd + " 0 1", pos.chess960());
            const auto rms = search(p, {});
            if (rms.empty()) break;
            const RootMove& best = rms[0];
            const int bestScore = capped(best);
            const bool missed = played != Move::NO_MOVE && played != best.move;
            // After a mistake of the opponent; simply taking back is no puzzle.
            const bool punish = haveBefore && before + bestScore >= margin &&
                                !(lastCaptured && best.move.to() == last.to());
            std::vector<Move> others;
            Movelist legal;
            p.legalMoves(legal);
            for (const auto& m : legal)
                if (m != best.move) others.push_back(m);
            if ((missed || punish) && !others.empty() && bestScore >= PUZZLE_LOST && !written.count(epd)) {
                const auto rmsOthers = search(p, others);
                const int second = rmsOthers.empty() ? bestScore : capped(rmsOthers[0]);
                if (bestScore - second >= margin && second < PUZZLE_WON) {
                    std::string line = epd + " bm " + p.toSan(best.move) + ";";
                    const int v = scoreOf(best);
                    if (v >= VALUE_MATE_IN_MAX_PLY) line += " dm " + std::to_string((VALUE_MATE - v + 1) / 2) + ";";
                    else line += " ce " + std::to_string(v) + ";";
                    line += " pv";
                    Position q = p;
                    std::size_t n = 0;
                    for (Move m : best.pv) {
                        if (n++ >= MAX_BEST_LINE || !q.isLegal(m)) break;
                        line += " " + q.toSan(m);
                        q.makeMove(m);
                    }
                    outFile << line << "; id \"" << puzzleId(g, pos) << "\";\n";
                    written.insert(epd);
                    ++found;
                }
            }
            if (played == Move::NO_MOVE) break;
            before = bestScore;
            haveBefore = true;
            last = played;
            lastCaptured = pos.isCapture(played);
            pos.makeMove(played);
            ++plies;
        }
        ++usedGames;
        total += found;
        out::line("info string puzzles: game " + std::to_string(gameNo) + " plies " + std::to_string(plies) +
                  " found " + std::to_string(found) + (stopNote.empty() ? "" : " (" + stopNote + ")"));
    });

    search_.setSilent(true);
    chess::pgn::StreamParser parser(in);
    parser.readGames(collector);
    search_.setSilent(false);
    outFile.close();
    const auto took = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - t0).count();
    if (usedGames == 0) {
        out::line("info string error: puzzles: no usable game in " + tok[1]);
        return 1;
    }
    if (!outFile) {
        out::line("info string error: puzzles: cannot write " + tok[2]);
        return 1;
    }
    out::line("info string puzzles: wrote " + tok[2] + " games " + std::to_string(usedGames) + " puzzles " +
              std::to_string(total) + " time " + std::to_string(took) + " ms");
    return 0;
}

}  // namespace sice
