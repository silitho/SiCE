// SiCE – tools: style fingerprint of a personality profile from self-play (FR-131, SPEC EXT-52).
// Plays the same random openings once with the default settings and once with the profile
// (the profile on both sides) and prints measured style numbers side by side.
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <filesystem>
#include <random>
#include <string>
#include <vector>

#include "options.h"
#include "output.h"
#include "profile_parser.h"
#include "tt.h"
#include "uci.h"

namespace sice {

namespace {

struct StyleStats {
    int games = 0, decisive = 0;
    long plies = 0;
    long captures = 0, recaptures = 0;  // recapture: capture on the square of the previous capture
    long pawnStorm = 0;                 // pawn advances into the enemy half next to the enemy king
    long sacrifices = 0;                // moves that lose material by static exchange (SEE < 0)
    long checks = 0;
    int castledSides = 0, sides = 0;
    long castlePlySum = 0;
};

int fileOf(Square s) { return s.index() & 7; }
int rankOf(Square s) { return s.index() >> 3; }

}  // namespace

// "fingerprint <profile> [games <n>] [depth <n>] [seed <n>]"; 0 ok, 1 failed, 2 bad args.
int Engine::cmdFingerprint(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: fingerprint <profile> [games <n>] [depth <n>] [seed <n>]";
    auto number = [](const std::string& v) {
        return !v.empty() && v.size() <= 9 && std::all_of(v.begin(), v.end(), [](char c) { return c >= '0' && c <= '9'; });
    };
    if (tok.size() < 2 || tok.size() % 2 == 1) {
        out::line(usage);
        return 2;
    }
    int games = 20, depth = 6;
    std::uint64_t seed = 1;
    for (std::size_t i = 2; i + 1 < tok.size(); i += 2) {
        const std::string key = toLower(tok[i]);
        if (!number(tok[i + 1])) {
            out::line(usage);
            return 2;
        }
        const int v = std::atoi(tok[i + 1].c_str());
        if (key == "games") games = std::clamp(v, 1, 10000);
        else if (key == "depth") depth = std::clamp(v, 1, 20);
        else if (key == "seed") seed = static_cast<std::uint64_t>(v);
        else {
            out::line(usage);
            return 2;
        }
    }
    std::string profile = tok[1];
    if (findProfile(profile).empty() && !findProfile(profile + ".txt").empty()) profile += ".txt";  // "tal"
    if (findProfile(profile).empty()) {
        out::line("info string error: personality file not found: " + tok[1]);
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
    const std::string previous = options.getString("PersonalityFile");

    constexpr int RANDOM_PLIES = 6;
    constexpr int MAX_PLIES = 300;
    constexpr int WIN_SCORE = 1000;

    // The openings: the same random plies for both runs.
    std::mt19937_64 rng(seed);
    std::vector<std::vector<Move>> openings;
    while (static_cast<int>(openings.size()) < games) {
        Position pos;
        pos.setStartpos(false);
        std::vector<Move> line;
        for (int i = 0; i < RANDOM_PLIES; ++i) {
            Movelist ml;
            pos.legalMoves(ml);
            if (ml.size() == 0) break;
            const Move m = ml[static_cast<int>(rng() % static_cast<std::uint64_t>(ml.size()))];
            pos.makeMove(m);
            line.push_back(m);
        }
        if (static_cast<int>(line.size()) == RANDOM_PLIES && pos.hasLegalMove()) openings.push_back(line);
    }

    auto play = [&](const std::string& profile, const std::string& label) {
        applyProfile(profile);
        SearchSettings set = currentSettings();
        set.threads = 1;
        set.multiPV = 1;
        set.npsLimit = 0;
        set.simulateThinking = false;
        set.useBitbases = false;
        StyleStats st;
        search_.setSilent(true);
        for (int g = 0; g < games; ++g) {
            Position pos;
            pos.setStartpos(false);
            for (const Move& m : openings[g]) pos.makeMove(m);
            TT.clear();
            search_.clear();
            bool decisive = false;
            int winRun = 0, ply = RANDOM_PLIES;
            int lastCaptureSq = -1;
            int castled[2] = {-1, -1};
            for (;; ++ply) {
                if (!pos.hasLegalMove()) {
                    decisive = pos.inCheck();
                    break;
                }
                if (pos.isFiftyMoveDraw() || pos.isInsufficientMaterial() || pos.isRepetition(2) || ply >= MAX_PLIES)
                    break;
                SearchLimits lim;
                lim.depth = depth;
                search_.start(pos, lim, set);
                search_.wait();
                const auto& rms = search_.lastRootMoves();
                if (rms.empty()) break;
                const Move m = rms[0].move;
                winRun = std::abs(rms[0].score) >= WIN_SCORE ? winRun + 1 : 0;
                if (winRun >= 4) {
                    decisive = true;
                    break;
                }
                const Color us = pos.sideToMove();
                const int side = us == Color::WHITE ? 0 : 1;
                const int to = m.to().index();
                if (m.typeOf() == Move::CASTLING) {
                    if (castled[side] < 0) castled[side] = ply;
                } else {
                    if (pos.isCapture(m)) {
                        ++st.captures;
                        if (to == lastCaptureSq) ++st.recaptures;
                    }
                    if (!pos.seeGe(m, 0)) ++st.sacrifices;
                    if (pos.movedPiece(m) == PieceType::PAWN) {
                        const Square ek = pos.kingSq(~us);
                        const int relRank = us == Color::WHITE ? rankOf(m.to()) : 7 - rankOf(m.to());
                        if (relRank >= 4 && std::abs(fileOf(m.to()) - fileOf(ek)) <= 1) ++st.pawnStorm;
                    }
                }
                if (pos.givesCheck(m)) ++st.checks;
                lastCaptureSq = pos.isCapture(m) ? to : -1;
                pos.makeMove(m);
            }
            ++st.games;
            st.plies += ply - RANDOM_PLIES;
            if (decisive) ++st.decisive;
            for (int s = 0; s < 2; ++s) {
                ++st.sides;
                if (castled[s] >= 0) {
                    ++st.castledSides;
                    st.castlePlySum += castled[s];
                }
            }
            out::line("info string fingerprint: " + label + " game " + std::to_string(g + 1) + "/" +
                      std::to_string(games));
        }
        search_.setSilent(false);
        return st;
    };

    const StyleStats base = play("", "default");
    const StyleStats prof = play(profile, std::filesystem::path(tok[1]).stem().string());
    applyProfile(previous);  // back to the profile that was active before

    auto fmt = [](double v, int decimals) {
        char buf[32];
        std::snprintf(buf, sizeof(buf), "%.*f", decimals, v);
        return std::string(buf);
    };
    auto per100 = [](long n, const StyleStats& s) { return s.plies ? 100.0 * n / s.plies : 0.0; };
    struct Row {
        const char* name;
        double a, b;
        int decimals;
    };
    const Row rows[] = {
        {"Average game length (plies)", double(base.plies) / base.games, double(prof.plies) / prof.games, 1},
        {"Draw rate (%)", 100.0 * (base.games - base.decisive) / base.games,
         100.0 * (prof.games - prof.decisive) / prof.games, 1},
        {"Captures per 100 plies", per100(base.captures, base), per100(prof.captures, prof), 1},
        {"Exchanges (recaptures) per 100 plies", per100(base.recaptures, base), per100(prof.recaptures, prof), 1},
        {"Checks per 100 plies", per100(base.checks, base), per100(prof.checks, prof), 1},
        {"Pawn storm moves per 100 plies", per100(base.pawnStorm, base), per100(prof.pawnStorm, prof), 1},
        {"Sacrifices (SEE < 0) per 100 plies", per100(base.sacrifices, base), per100(prof.sacrifices, prof), 1},
        {"Castled (% of sides)", 100.0 * base.castledSides / base.sides, 100.0 * prof.castledSides / prof.sides, 1},
        {"Average castling move", base.castledSides ? base.castlePlySum / 2.0 / base.castledSides + 1 : 0.0,
         prof.castledSides ? prof.castlePlySum / 2.0 / prof.castledSides + 1 : 0.0, 1},
    };
    char head[160];
    std::snprintf(head, sizeof(head), "%-38s %10s %10s", "Style fingerprint", "default", std::filesystem::path(tok[1]).stem().string().substr(0, 10).c_str());
    out::line(head);
    for (const Row& r : rows) {
        char buf[160];
        std::snprintf(buf, sizeof(buf), "%-38s %10s %10s", r.name, fmt(r.a, r.decimals).c_str(),
                      fmt(r.b, r.decimals).c_str());
        out::line(buf);
    }
    out::line(std::to_string(games) + " self-play games each, depth " + std::to_string(depth) + ", seed " +
              std::to_string(seed));
    return 0;
}

}  // namespace sice
