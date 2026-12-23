// SiCE – tools: style fingerprint of a personality profile from self-play (FR-131, SPEC EXT-52).
// Plays the same random openings once with the default settings and once with the profile
// (the profile on both sides) and prints measured style numbers side by side. The
// aggressiveness values follow the EAS tool by Stefan Pohl (FR-173, SPEC EXT-76).
#include <algorithm>
#include <cstdint>
#include <filesystem>
#include <random>
#include <string>
#include <vector>

#include "options.h"
#include "output.h"
#include "profile_parser.h"
#include "style.h"
#include "tt.h"
#include "uci.h"

namespace sice {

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
            GameMaterial material;  // after each ply, the opening included
            for (const Move& m : openings[g]) {
                pos.makeMove(m);
                material.push_back(materialOf(pos));
            }
            TT.clear();
            search_.clear();
            bool decisive = false;
            int winner = 0;  // 0 White, 1 Black
            bool endgame = isEndgame(pos);
            int winRun = 0, ply = RANDOM_PLIES;
            int lastCaptureSq = -1;
            int castled[2] = {-1, -1};
            for (;; ++ply) {
                if (!pos.hasLegalMove()) {
                    decisive = pos.inCheck();
                    winner = pos.sideToMove() == Color::WHITE ? 1 : 0;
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
                    winner = (rms[0].score > 0) == (pos.sideToMove() == Color::WHITE) ? 0 : 1;
                    break;
                }
                const Color us = pos.sideToMove();
                const int side = us == Color::WHITE ? 0 : 1;
                const int to = m.to().index();
                if (m.typeOf() == Move::CASTLING && castled[side] < 0) castled[side] = ply;
                st.countMove(pos, m, lastCaptureSq);
                lastCaptureSq = pos.isCapture(m) ? to : -1;
                pos.makeMove(m);
                material.push_back(materialOf(pos));
                endgame = endgame || isEndgame(pos);
            }
            if (decisive) {
                st.wins.push_back({ply, firstSacrifice(material, winner)});
            } else {
                for (int s = 0; s < 2; ++s) {
                    ++st.drawSides;
                    if (isBadDraw(material, s, endgame)) ++st.badDraws;
                }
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

    printStyleTable("Style fingerprint", "default", base, std::filesystem::path(tok[1]).stem().string(), prof, "plies");
    out::line(std::to_string(games) + " self-play games each, depth " + std::to_string(depth) + ", seed " +
              std::to_string(seed));
    return 0;
}

}  // namespace sice
