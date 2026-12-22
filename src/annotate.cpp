// SiCE – tools: PGN annotation (FR-112, SPEC EXT-25). Searches every main-line move of the
// games in a PGN file and writes them with evaluations, marks and better lines.
#include <algorithm>
#include <cctype>
#include <chrono>
#include <fstream>
#include <functional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "options.h"
#include "output.h"
#include "tt.h"
#include "uci.h"

namespace sice {

namespace {

constexpr std::size_t MAX_BEST_LINE = 8;  // plies of the better line in a variation
constexpr int LOSS_SCORE_CAP = 1000;      // cp: scores beyond +-10 pawns count as equal for the average loss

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
    };
    explicit GameCollector(std::function<void(const Game&)> onGame) : onGame_(std::move(onGame)) {}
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

}  // namespace

// FR-112, FR-170, SPEC EXT-25: "annotate <pgn> <out> [time <ms>] [margin <cp>]".
int Engine::cmdAnnotate(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: annotate <pgn> <out> [time <ms>] [margin <cp>]";
    if (tok.size() < 3 || tok.size() % 2 == 0) {
        out::line(usage);
        return 2;
    }
    std::int64_t ms = 1000;
    int margin = 50;
    for (std::size_t i = 3; i + 1 < tok.size(); i += 2) {
        const std::string key = toLower(tok[i]);
        const std::string& val = tok[i + 1];
        const bool number = !val.empty() && val.size() <= 9 &&
                            std::all_of(val.begin(), val.end(), [](char c) { return c >= '0' && c <= '9'; });
        if (key == "time" && number) ms = std::clamp<std::int64_t>(std::stoll(val), 1, 3600000);
        else if (key == "margin" && number) margin = std::clamp(std::stoi(val), 1, 10000);
        else {
            out::line(usage);
            return 2;
        }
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
        std::string fen, variant, result = "*";
        for (const auto& [k, v] : g.headers) {
            if (k == "FEN") fen = v;
            else if (k == "Variant") variant = v;
            else if (k == "Result") result = v;
        }
        std::string lowVariant = toLower(variant);
        Position pos;
        bool ok = lowVariant.empty() || lowVariant == "standard" || lowVariant == "chess960" ||
                  lowVariant == "fischerandom";
        const bool c960 = lowVariant == "chess960" || lowVariant == "fischerandom";
        if (ok) {
            if (fen.empty()) pos.setStartpos(c960);
            else ok = pos.setFen(fen, c960 || Position::fenLooksLike960(fen));
        }
        if (!ok) {
            out::line("info string error: annotate: game " + std::to_string(gameNo) +
                      ": unsupported variant or invalid FEN, skipped");
            return;
        }
        TT.clear();
        search_.clear();

        std::string header;
        for (const auto& [k, v] : g.headers)
            if (k != "Annotator") header += "[" + k + " \"" + escapeHeader(v) + "\"]\n";
        header += std::string("[Annotator \"SiCE ") + SICE_VERSION + "\"]\n\n";

        MoveText text;
        bool needNumber = true;
        int plies = 0, mistakes = 0;
        SideStats white, black;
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
            std::string nag;
            if (best.move != played && loss >= margin) {
                const bool blunder = loss >= 3 * margin;
                nag = blunder ? "$4" : "$2";
                ++(blunder ? side.blunders : side.mistakes);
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
            pos.makeMove(played);
            needNumber = true;  // after a comment Black's move needs its number again
            ++plies;
        }
        if (!stopNote.empty()) text.add("{" + stopNote + "}");
        const std::string summary = "White: " + white.text() + " | Black: " + black.text();
        if (plies > 0) text.add("{" + summary + "}");
        text.add(result);
        outFile << header << text.finish() << "\n";
        ++annotated;
        totalMistakes += mistakes;
        out::line("info string annotate: game " + std::to_string(gameNo) + " plies " + std::to_string(plies) +
                  " marked " + std::to_string(mistakes) + (stopNote.empty() ? "" : " (" + stopNote + ")"));
        if (plies > 0) out::line("info string annotate: game " + std::to_string(gameNo) + " " + summary);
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
    out::line("info string annotate: wrote " + tok[2] + " games " + std::to_string(annotated) + " marked " +
              std::to_string(totalMistakes) + " time " + std::to_string(sec) + " ms");
    return 0;
}

}  // namespace sice
