// SiCE – tools: training data for the Texel tuner from self-play (FR-74, SPEC EXT-28).
// Writes quiet positions of fixed-depth self-play games with the game result and the search score
// (side to move, FR-159) as EPD lines "<FEN> c9 \"1-0\"; ce 35;", the format the tuner reads (TUN-01).
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <fstream>
#include <random>
#include <string>
#include <utility>
#include <vector>

#include "options.h"
#include "output.h"
#include "tt.h"
#include "uci.h"

namespace sice {

// "datagen <out> <games> [depth <n>] [random <plies>] [seed <n>]"; 0 ok, 1 failed, 2 bad args.
int Engine::cmdDatagen(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: datagen <out> <games> [depth <n>] [random <plies>] [seed <n>]";
    auto number = [](const std::string& v) {
        return !v.empty() && v.size() <= 9 && std::all_of(v.begin(), v.end(), [](char c) { return c >= '0' && c <= '9'; });
    };
    if (tok.size() < 3 || tok.size() % 2 == 0 || !number(tok[2])) {
        out::line(usage);
        return 2;
    }
    const int games = std::clamp(std::atoi(tok[2].c_str()), 1, 10000000);
    int depth = 6, randomPlies = 8;
    std::uint64_t seed = 1;
    for (std::size_t i = 3; i + 1 < tok.size(); i += 2) {
        const std::string key = toLower(tok[i]);
        if (!number(tok[i + 1])) {
            out::line(usage);
            return 2;
        }
        const int v = std::atoi(tok[i + 1].c_str());
        if (key == "depth") depth = std::clamp(v, 1, 30);
        else if (key == "random") randomPlies = std::clamp(v, 0, 40);
        else if (key == "seed") seed = static_cast<std::uint64_t>(v);
        else {
            out::line(usage);
            return 2;
        }
    }
    std::ofstream file(tok[1], std::ios::binary | std::ios::trunc);
    if (!file) {
        out::line("info string error: datagen: cannot write " + tok[1]);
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
    set.variety = 0;
    set.useBitbases = false;  // reproducible: the bitbases are built in the background

    constexpr int MIN_PLY = 16;         // positions are taken from this ply on
    constexpr int MAX_PLIES = 400;      // longer games count as draws
    constexpr int WIN_SCORE = 1500;     // adjudicated as a win after 4 plies at or above this
    constexpr int DRAW_SCORE = 10;      // adjudicated as a draw after 12 plies within this ...
    constexpr int DRAW_FROM_PLY = 80;   // ... from this ply on
    constexpr int MAX_SAMPLE_SCORE = 2000;

    std::mt19937_64 rng(seed);
    const auto t0 = std::chrono::steady_clock::now();
    std::size_t positions = 0;
    int wins = 0, draws = 0, losses = 0, played = 0;
    search_.setSilent(true);
    for (int g = 0; g < games; ++g) {
        Position pos;
        pos.setStartpos(false);
        // Random opening; restart if it ends the game.
        bool ok = true;
        for (int i = 0; i < randomPlies && ok; ++i) {
            Movelist ml;
            pos.legalMoves(ml);
            if (ml.size() == 0) ok = false;
            else pos.makeMove(ml[static_cast<int>(rng() % static_cast<std::uint64_t>(ml.size()))]);
        }
        if (!ok || !pos.hasLegalMove()) {
            --g;
            continue;
        }
        TT.clear();
        search_.clear();
        std::vector<std::pair<std::string, int>> samples;  // FEN, search score of the side to move
        double result = 0.5;  // White's view
        int winRun = 0, lossRun = 0, drawRun = 0;
        for (int ply = randomPlies;; ++ply) {
            if (!pos.hasLegalMove()) {
                result = pos.inCheck() ? (pos.sideToMove() == Color::WHITE ? 0.0 : 1.0) : 0.5;
                break;
            }
            if (pos.isFiftyMoveDraw() || pos.isInsufficientMaterial() || pos.isRepetition(2) || ply >= MAX_PLIES) {
                result = 0.5;
                break;
            }
            SearchLimits lim;
            lim.depth = depth;
            search_.start(pos, lim, set);
            search_.wait();
            const auto& rms = search_.lastRootMoves();
            if (rms.empty()) break;
            const Move best = rms[0].move;
            const int score = rms[0].score;
            const int white = pos.sideToMove() == Color::WHITE ? score : -score;
            winRun = white >= WIN_SCORE ? winRun + 1 : 0;
            lossRun = white <= -WIN_SCORE ? lossRun + 1 : 0;
            drawRun = (ply >= DRAW_FROM_PLY && std::abs(white) <= DRAW_SCORE) ? drawRun + 1 : 0;
            if (winRun >= 4) {
                result = 1.0;
                break;
            }
            if (lossRun >= 4) {
                result = 0.0;
                break;
            }
            if (drawRun >= 12) {
                result = 0.5;
                break;
            }
            // Quiet positions only: not in check, best move neither capture nor promotion.
            if (ply >= MIN_PLY && !pos.inCheck() && !pos.isTactical(best) && std::abs(score) < MAX_SAMPLE_SCORE)
                samples.emplace_back(pos.fen(), score);
            pos.makeMove(best);
        }
        const char* res = result == 1.0 ? "1-0" : result == 0.0 ? "0-1" : "1/2-1/2";
        for (const auto& [fen, score] : samples) file << fen << " c9 \"" << res << "\"; ce " << score << ";\n";
        positions += samples.size();
        ++played;
        (result == 1.0 ? wins : result == 0.0 ? losses : draws)++;
        if (played % 10 == 0 || played == games)
            out::line("info string datagen: games " + std::to_string(played) + " positions " + std::to_string(positions) +
                      " (+" + std::to_string(wins) + " =" + std::to_string(draws) + " -" + std::to_string(losses) + ")");
    }
    search_.setSilent(false);
    file.close();
    if (!file) {
        out::line("info string error: datagen: cannot write " + tok[1]);
        return 1;
    }
    const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - t0).count();
    out::line("info string datagen: wrote " + tok[1] + " games " + std::to_string(played) + " positions " +
              std::to_string(positions) + " time " + std::to_string(ms) + " ms");
    return 0;
}

}  // namespace sice
