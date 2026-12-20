// SiCE – tools: Monte Carlo analysis of a position (FR-118, SPEC EXT-54).
// Plays many fast self-play games from the current position and reports the win, draw and loss
// rates and the most frequent continuations. An analysis tool, not a search mode (see mcts.cpp).
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <map>
#include <random>
#include <string>
#include <vector>

#include "options.h"
#include "output.h"
#include "tt.h"
#include "uci.h"

namespace sice {

// "montecarlo [games <n>] [depth <n>] [seed <n>]"; 0 ok, 2 bad args.
int Engine::cmdMonteCarlo(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: montecarlo [games <n>] [depth <n>] [seed <n>]";
    auto number = [](const std::string& v) {
        return !v.empty() && v.size() <= 9 && std::all_of(v.begin(), v.end(), [](char c) { return c >= '0' && c <= '9'; });
    };
    if (tok.size() % 2 == 0) {
        out::line(usage);
        return 2;
    }
    int games = 100, depth = 6;
    std::uint64_t seed = 1;
    for (std::size_t i = 1; i + 1 < tok.size(); i += 2) {
        const std::string key = toLower(tok[i]);
        if (!number(tok[i + 1])) {
            out::line(usage);
            return 2;
        }
        const int v = std::atoi(tok[i + 1].c_str());
        if (key == "games") games = std::clamp(v, 1, 100000);
        else if (key == "depth") depth = std::clamp(v, 1, 20);
        else if (key == "seed") seed = static_cast<std::uint64_t>(v);
        else {
            out::line(usage);
            return 2;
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
    const Position root = pos_;
    if (!root.hasLegalMove()) {
        out::line("info string montecarlo: the game is over in this position");
        return 0;
    }

    SearchSettings set = currentSettings();
    set.threads = 1;
    set.multiPV = 3;
    set.npsLimit = 0;
    set.evalBlur = 0;
    set.skillLevel = 20;
    set.knowledge = 100;
    set.moveError = 0;
    set.blunderError = 0;
    set.contempt = 0;
    set.variety = 0;
    set.simulateThinking = false;
    set.useBitbases = false;

    constexpr int RANDOM_PLIES = 16;  // vary among near-equal moves during the first plies
    constexpr int VARY_MARGIN = 25;   // cp
    constexpr int MAX_PLIES = 300;
    constexpr int WIN_SCORE = 1000;   // adjudicated after 4 plies at or above this
    constexpr int DRAW_SCORE = 10;    // adjudicated as a draw after 12 plies within this ...
    constexpr int DRAW_AFTER = 40;    // ... from this many plies on
    constexpr int LINE_PLIES = 3;     // length of the continuations counted

    struct Tally {
        int win = 0, draw = 0, loss = 0;  // from the view of the side to move at the root
        int total() const { return win + draw + loss; }
    };
    Tally all;
    std::map<std::string, Tally> lines;
    std::mt19937_64 rng(seed);
    const Color us = root.sideToMove();

    search_.setSilent(true);
    for (int g = 0; g < games; ++g) {
        Position pos = root;
        TT.clear();
        search_.clear();
        std::string line;
        int result = 0;  // +1 win, 0 draw, -1 loss for us
        int winRun = 0, lossRun = 0, drawRun = 0;
        for (int ply = 0;; ++ply) {
            if (!pos.hasLegalMove()) {
                if (pos.inCheck()) result = pos.sideToMove() == us ? -1 : 1;
                break;
            }
            if (pos.isFiftyMoveDraw() || pos.isInsufficientMaterial() || pos.isRepetition(2) || ply >= MAX_PLIES) break;
            SearchLimits lim;
            lim.depth = depth;
            search_.start(pos, lim, set);
            search_.wait();
            const auto& rms = search_.lastRootMoves();
            if (rms.empty()) break;
            std::size_t pick = 0;
            if (ply < RANDOM_PLIES) {
                std::size_t n = 1;
                while (n < rms.size() && n < 3 && rms[n].score != -VALUE_INF &&
                       std::abs(rms[0].score) < VALUE_TB_WIN_IN_MAX_PLY && rms[n].score >= rms[0].score - VARY_MARGIN)
                    ++n;
                pick = static_cast<std::size_t>(rng() % n);
            }
            const Move m = rms[pick].move;
            const int score = pos.sideToMove() == us ? rms[0].score : -rms[0].score;
            winRun = score >= WIN_SCORE ? winRun + 1 : 0;
            lossRun = score <= -WIN_SCORE ? lossRun + 1 : 0;
            drawRun = (ply >= DRAW_AFTER && std::abs(score) <= DRAW_SCORE) ? drawRun + 1 : 0;
            if (winRun >= 4 || lossRun >= 4) {
                result = winRun >= 4 ? 1 : -1;
                break;
            }
            if (drawRun >= 12) break;
            if (ply < LINE_PLIES) {
                if (pos.sideToMove() == Color::WHITE || ply == 0)
                    line += (line.empty() ? "" : " ") + std::to_string(pos.fullmoveNumber()) +
                            (pos.sideToMove() == Color::WHITE ? "." : "...");
                line += (line.empty() || line.back() == '.' ? "" : " ") + pos.toSan(m);
            }
            pos.makeMove(m);
        }
        Tally& t = lines[line];
        (result > 0 ? all.win : result < 0 ? all.loss : all.draw)++;
        (result > 0 ? t.win : result < 0 ? t.loss : t.draw)++;
        if ((g + 1) % 10 == 0 || g + 1 == games)
            out::line("info string montecarlo: games " + std::to_string(g + 1) + "/" + std::to_string(games) + " +" +
                      std::to_string(all.win) + " =" + std::to_string(all.draw) + " -" + std::to_string(all.loss));
    }
    search_.setSilent(false);

    auto pct = [](int n, int total) {
        char buf[16];
        std::snprintf(buf, sizeof(buf), "%.1f", total ? 100.0 * n / total : 0.0);
        return std::string(buf);
    };
    const int n = all.total();
    const std::string side = us == Color::WHITE ? "White" : "Black";
    out::line("Monte Carlo: " + std::to_string(n) + " games at depth " + std::to_string(depth) + ", " + side +
              " to move");
    out::line(side + " wins " + pct(all.win, n) + " %, draws " + pct(all.draw, n) + " %, loses " + pct(all.loss, n) +
              " % (score " + pct(2 * all.win + all.draw, 2 * n) + " %)");
    std::vector<std::pair<std::string, Tally>> sorted(lines.begin(), lines.end());
    std::sort(sorted.begin(), sorted.end(), [](const auto& a, const auto& b) {
        return a.second.total() != b.second.total() ? a.second.total() > b.second.total() : a.first < b.first;
    });
    out::line("Most frequent continuations (wins/draws/losses for " + side + "):");
    for (std::size_t i = 0; i < sorted.size() && i < 8; ++i) {
        const Tally& t = sorted[i].second;
        out::line("  " + sorted[i].first + "  " + std::to_string(t.total()) + (t.total() == 1 ? " game  +" : " games  +") + std::to_string(t.win) +
                  " =" + std::to_string(t.draw) + " -" + std::to_string(t.loss) + "  score " +
                  pct(2 * t.win + t.draw, 2 * t.total()) + " %");
    }
    return 0;
}

}  // namespace sice
