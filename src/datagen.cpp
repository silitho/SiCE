// SiCE – tools: training data for the Texel tuner from self-play (FR-74, SPEC EXT-28).
// Writes quiet positions of fixed-depth self-play games with the game result and the search score
// (side to move, FR-159) as EPD lines "<FEN> c9 \"1-0\"; ce 35;", the format the tuner reads (TUN-01).
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <fstream>
#include <map>
#include <memory>
#include <mutex>
#include <new>
#include <random>
#include <string>
#include <utility>
#include <vector>

#include "bitbase.h"
#include "nativethread.h"
#include "options.h"
#include "output.h"
#include "syzygy.h"
#include "tt.h"
#include "uci.h"

namespace sice {

namespace {

constexpr int MIN_PLY = 16;         // positions are taken from this ply on
constexpr int MAX_PLIES = 400;      // longer games count as draws
constexpr int WIN_SCORE = 1500;     // adjudicated as a win after 4 plies at or above this
constexpr int DRAW_SCORE = 10;      // adjudicated as a draw after 12 plies within this ...
constexpr int DRAW_FROM_PLY = 80;   // ... from this ply on
constexpr int MAX_SAMPLE_SCORE = 2000;

// One thread of datagen: a hash table and a search of its own.
struct Generator {
    Generator(std::size_t hashMb, bool largePages, int firstThread) : search(tt, firstThread) {
        tt.setLargePages(largePages);
        tt.resize(hashMb);
        search.setSilent(true);
    }
    TranspositionTable tt;
    SearchManager search;
};

enum class TbSource { None, Syzygy, Bitbase };

struct GameData {
    std::vector<std::pair<std::string, int>> samples;  // FEN, search score of the side to move
    double result = 0.5;                               // White's view
    TbSource source = TbSource::None;                  // tables that decided the game (FR-160)
};

// Plays the random opening moves; false if they end the game.
bool randomOpening(Position& pos, int plies, std::mt19937_64& rng) {
    pos.setStartpos(false);
    for (int i = 0; i < plies; ++i) {
        Movelist ml;
        pos.legalMoves(ml);
        if (ml.size() == 0) return false;
        pos.makeMove(ml[static_cast<int>(rng() % static_cast<std::uint64_t>(ml.size()))]);
    }
    return pos.hasLegalMove();
}

// FR-160: result of the position from the Syzygy tables or, where they do not answer, from the
// built-in bitbases. False if neither covers it.
bool probeTables(const Position& pos, const SearchSettings& set, bool bitbases, GameData& game) {
    int wdl = tb::PROBE_FAILED;  // side to move
    // Fathom needs a 50-move counter of 0. The capture that leads into the tables sets it to 0.
    if (set.useSyzygy && tb::probeable(pos, set.tbProbeLimit)) {
        wdl = tb::probeWdl(pos);
        if (!set.tbRule50 && wdl != tb::PROBE_FAILED) wdl = wdl > 0 ? 2 : wdl < 0 ? -2 : 0;
    }
    game.source = TbSource::Syzygy;
    // Tables with 4 pieces and pawns take up to 90 s to compute, so only the quick ones are used.
    const bool quick = pos.pieceCount() < bitbase::MAX_PIECES ||
                       (pos.pieceCount() == bitbase::MAX_PIECES && pos.pieces(PieceType::PAWN).empty());
    if (wdl == tb::PROBE_FAILED && bitbases && quick) {
        bitbase::prepareAndWait(pos);  // waiting keeps the data reproducible
        const int b = bitbase::probe(pos);
        if (b != bitbase::PROBE_FAILED) wdl = b;
        game.source = TbSource::Bitbase;
    }
    if (wdl == tb::PROBE_FAILED) {
        game.source = TbSource::None;
        return false;
    }
    // Cursed wins and blessed losses (1, -1) are draws under the 50-move rule.
    const double own = wdl == 2 ? 1.0 : wdl == -2 ? 0.0 : 0.5;
    game.result = pos.sideToMove() == Color::WHITE ? own : 1.0 - own;
    return true;
}

GameData playGame(Generator& gen, Position& pos, int firstPly, int depth, const SearchSettings& set, bool bitbases) {
    gen.tt.clear();
    gen.search.clear();
    GameData game;
    int winRun = 0, lossRun = 0, drawRun = 0;
    for (int ply = firstPly;; ++ply) {
        if (!pos.hasLegalMove()) {
            game.result = pos.inCheck() ? (pos.sideToMove() == Color::WHITE ? 0.0 : 1.0) : 0.5;
            break;
        }
        if (pos.isFiftyMoveDraw() || pos.isInsufficientMaterial() || pos.isRepetition(2) || ply >= MAX_PLIES) {
            game.result = 0.5;
            break;
        }
        if (probeTables(pos, set, bitbases, game)) break;
        SearchLimits lim;
        lim.depth = depth;
        gen.search.start(pos, lim, set);
        gen.search.wait();
        const auto& rms = gen.search.lastRootMoves();
        if (rms.empty()) break;
        const Move best = rms[0].move;
        const int score = rms[0].score;
        const int white = pos.sideToMove() == Color::WHITE ? score : -score;
        winRun = white >= WIN_SCORE ? winRun + 1 : 0;
        lossRun = white <= -WIN_SCORE ? lossRun + 1 : 0;
        drawRun = (ply >= DRAW_FROM_PLY && std::abs(white) <= DRAW_SCORE) ? drawRun + 1 : 0;
        if (winRun >= 4) {
            game.result = 1.0;
            break;
        }
        if (lossRun >= 4) {
            game.result = 0.0;
            break;
        }
        if (drawRun >= 12) {
            game.result = 0.5;
            break;
        }
        // Quiet positions only: not in check, best move neither capture nor promotion.
        if (ply >= MIN_PLY && !pos.inCheck() && !pos.isTactical(best) && std::abs(score) < MAX_SAMPLE_SCORE)
            game.samples.emplace_back(pos.fen(), score);
        pos.makeMove(best);
    }
    return game;
}

}  // namespace

// "datagen <out> <games> [depth <n>] [random <plies>] [seed <n>] [threads <n>]"; 0 ok, 1 failed, 2 bad args.
int Engine::cmdDatagen(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: datagen <out> <games> [depth <n>] [random <plies>] [seed <n>] [threads <n>]";
    auto number = [](const std::string& v) {
        return !v.empty() && v.size() <= 9 && std::all_of(v.begin(), v.end(), [](char c) { return c >= '0' && c <= '9'; });
    };
    if (tok.size() < 3 || tok.size() % 2 == 0 || !number(tok[2])) {
        out::line(usage);
        return 2;
    }
    const int games = std::clamp(std::atoi(tok[2].c_str()), 1, 10000000);
    int depth = 6, randomPlies = 8, threads = 1;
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
        else if (key == "threads") threads = std::clamp(v, 1, 256);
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
    SearchSettings set = currentSettings();
    set.multiPV = 1;
    set.simulateThinking = false;
    set.variety = 0;
    const bool bitbases = set.useBitbases;  // for the results of the games (FR-160)
    set.useBitbases = false;  // not in the search: they are built in the background, not reproducible

    // Every thread plays whole games with a hash table and a search of its own, so a game does not
    // depend on the other games.
    threads = std::min(threads, games);
    std::vector<std::unique_ptr<Generator>> generators;
    try {
        for (int i = 0; i < threads; ++i)
            generators.push_back(std::make_unique<Generator>(static_cast<std::size_t>(options.getInt("Hash")),
                                                             options.getBool("Large Pages"), i * set.threads));
    } catch (const std::bad_alloc&) {
        out::line("info string error: datagen: not enough memory for " + std::to_string(threads) +
                  " hash tables of " + std::to_string(options.getInt("Hash")) + " MB");
        return 1;
    }

    const auto t0 = std::chrono::steady_clock::now();
    std::mt19937_64 rng(seed);
    std::mutex openingMutex, resultMutex;
    int nextGame = 0;                // guarded by openingMutex, like rng
    std::map<int, GameData> waiting;  // guarded by resultMutex, like everything below
    std::size_t positions = 0;
    int wins = 0, draws = 0, losses = 0, played = 0, bySyzygy = 0, byBitbases = 0;

    // The openings are drawn in the order of the games and the games are written in this order, so
    // the file does not depend on the number of threads.
    auto drawOpening = [&](Position& pos) {
        std::lock_guard<std::mutex> lock(openingMutex);
        if (nextGame >= games) return -1;
        while (!randomOpening(pos, randomPlies, rng)) {}
        return nextGame++;
    };
    auto write = [&](int game, GameData data) {
        std::lock_guard<std::mutex> lock(resultMutex);
        waiting.emplace(game, std::move(data));
        for (auto it = waiting.begin(); it != waiting.end() && it->first == played; it = waiting.erase(it)) {
            const GameData& d = it->second;
            const char* res = d.result == 1.0 ? "1-0" : d.result == 0.0 ? "0-1" : "1/2-1/2";
            for (const auto& [fen, score] : d.samples) file << fen << " c9 \"" << res << "\"; ce " << score << ";\n";
            positions += d.samples.size();
            ++played;
            (d.result == 1.0 ? wins : d.result == 0.0 ? losses : draws)++;
            if (d.source == TbSource::Syzygy) ++bySyzygy;
            if (d.source == TbSource::Bitbase) ++byBitbases;
            if (played % 10 == 0 || played == games)
                out::line("info string datagen: games " + std::to_string(played) + " positions " + std::to_string(positions) +
                          " (+" + std::to_string(wins) + " =" + std::to_string(draws) + " -" + std::to_string(losses) + ")");
        }
    };
    {
        std::vector<NativeThread> pool;
        for (auto& g : generators)
            pool.emplace_back([&, gen = g.get()] {
                Position pos;
                for (int game; (game = drawOpening(pos)) >= 0;)
                    write(game, playGame(*gen, pos, randomPlies, depth, set, bitbases));
            });
    }  // joins the threads
    file.close();
    if (!file) {
        out::line("info string error: datagen: cannot write " + tok[1]);
        return 1;
    }
    const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - t0).count();
    out::line("info string datagen: tablebase results " + std::to_string(bySyzygy + byBitbases) + " (syzygy " +
              std::to_string(bySyzygy) + ", bitbases " + std::to_string(byBitbases) + ")");
    out::line("info string datagen: wrote " + tok[1] + " games " + std::to_string(played) + " positions " +
              std::to_string(positions) + " time " + std::to_string(ms) + " ms");
    return 0;
}

}  // namespace sice
