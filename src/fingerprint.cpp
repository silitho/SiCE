// SiCE – tools: style fingerprint of a personality profile from self-play (FR-131, SPEC EXT-52).
// Plays the same random openings once with the default settings and once with the profile
// (the profile on both sides) and prints measured style numbers side by side. The
// aggressiveness values follow the EAS tool by Stefan Pohl (FR-173, SPEC EXT-76).
#include <algorithm>
#include <array>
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

struct Win {
    int plies = 0;
    int sacPly = 0;  // ply at which the winner's first sacrifice is complete, 0 = none
};

struct StyleStats {
    int games = 0, decisive = 0;
    long plies = 0;
    long captures = 0, recaptures = 0;  // recapture: capture on the square of the previous capture
    long pawnStorm = 0;                 // pawn advances into the enemy half next to the enemy king
    long sacrifices = 0;                // moves that lose material by static exchange (SEE < 0)
    long checks = 0;
    int castledSides = 0, sides = 0;
    long castlePlySum = 0;
    std::vector<Win> wins;
    int badDraws = 0;  // seen from each side, so up to two per draw
};

// Material of one side after a move and the opponent's surplus over it.
struct SideMaterial {
    int queens, rooks, minors, pawns;
    int dQueens, dRooks, dMinors, dPawns;
};
using GameMaterial = std::vector<std::array<SideMaterial, 2>>;  // per ply, [0] White, [1] Black

std::array<SideMaterial, 2> materialOf(const Position& pos) {
    int n[2][4];
    for (int s = 0; s < 2; ++s) {
        const Color c = s == 0 ? Color::WHITE : Color::BLACK;
        n[s][0] = pos.pieces(PieceType::QUEEN, c).count();
        n[s][1] = pos.pieces(PieceType::ROOK, c).count();
        n[s][2] = pos.pieces(PieceType::KNIGHT, c).count() + pos.pieces(PieceType::BISHOP, c).count();
        n[s][3] = pos.pieces(PieceType::PAWN, c).count();
    }
    auto side = [&](int s) {
        const int* a = n[s];
        const int* b = n[1 - s];
        return SideMaterial{a[0], a[1], a[2], a[3], b[0] - a[0], b[1] - a[1], b[2] - a[2], b[3] - a[3]};
    };
    return {side(0), side(1)};
}

// Ply at which the first sacrifice of a side (0 White, 1 Black) is complete, 0 = none. As in the
// EAS tool a sacrifice is a deficit that stays the same for 8 plies while the side still has a
// queen (or gave up exactly the queen) and three pawns: at least 1 pawn unit (1, 3, 3, 5, 9), or
// two pawns if only pawns are missing. A single missing pawn needs 12 plies and a queen on the
// board with few other pieces.
int firstSacrifice(const GameMaterial& game, int side) {
    int run = 0, pawnRun = 0;
    std::array<int, 4> last{};
    for (std::size_t i = 0; i < game.size(); ++i) {
        const SideMaterial& m = game[i][side];
        const bool onlyPawns = m.dQueens == 0 && m.dRooks == 0 && m.dMinors == 0;
        const int deficit = 9 * m.dQueens + 5 * m.dRooks + 3 * m.dMinors + m.dPawns;
        const std::array<int, 4> kind{m.dQueens, m.dRooks, m.dMinors, std::min(m.dPawns, 1)};
        const bool sac = deficit >= (onlyPawns ? 2 : 1) && m.pawns >= 3 && (m.queens >= 1 || m.dQueens == 1);
        run = !sac ? 0 : kind == last ? run + 1 : 1;
        last = kind;
        const bool fewPieces = (m.rooks <= 1 && m.minors <= 4) ||
                               (m.rooks == 2 && (m.minors <= 2 || (m.minors == 3 && m.pawns <= 6) ||
                                                 (m.minors == 4 && m.pawns <= 5)));
        pawnRun = onlyPawns && m.dPawns == 1 && m.queens == 1 && fewPieces ? pawnRun + 1 : 0;
        if (run == 9 || pawnRun == 13) return static_cast<int>(i) + 1;  // 8 and 12 plies later
    }
    return 0;
}

// Endgame material as the EAS tool defines it for draws: few pieces on both sides, or few pawns.
bool isEndgame(const Position& pos) {
    bool fewPieces = true;
    int pawns[2], queens[2];
    for (int s = 0; s < 2; ++s) {
        const Color c = s == 0 ? Color::WHITE : Color::BLACK;
        const int q = pos.pieces(PieceType::QUEEN, c).count(), r = pos.pieces(PieceType::ROOK, c).count();
        const int minors = pos.pieces(PieceType::KNIGHT, c).count() + pos.pieces(PieceType::BISHOP, c).count();
        fewPieces &= (q == 0 && r <= 1 && minors <= 2) || (q == 0 && r <= 2 && minors <= 1) ||
                     (q <= 1 && r == 0 && minors <= 2) || (q <= 1 && r <= 1 && minors == 0) ||
                     (q == 0 && r == 0 && minors <= 4);
        pawns[s] = pos.pieces(PieceType::PAWN, c).count();
        queens[s] = q;
    }
    auto fewPawns = [&](int s) { return pawns[s] <= (queens[s] == 0 ? 4 : 3); };
    return fewPieces || (fewPawns(0) && fewPawns(1));
}

// Share in %, -1 (shown as "-") if there is nothing to count.
double percent(long n, long total) { return total ? 100.0 * n / total : -1.0; }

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
                material.push_back(materialOf(pos));
                endgame = endgame || isEndgame(pos);
            }
            if (decisive) {
                st.wins.push_back({ply, firstSacrifice(material, winner)});
            } else {
                // Bad draw for a side: drawn before the endgame or with material ahead (the other
                // side sacrificed), but never when the side itself had been behind.
                const bool behind[2] = {firstSacrifice(material, 0) > 0, firstSacrifice(material, 1) > 0};
                for (int s = 0; s < 2; ++s)
                    if (!behind[s] && (!endgame || behind[1 - s])) ++st.badDraws;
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
        if (v < 0) return std::string("-");
        char buf[32];
        std::snprintf(buf, sizeof(buf), "%.*f", decimals, v);
        return std::string(buf);
    };
    auto per100 = [](long n, const StyleStats& s) { return s.plies ? 100.0 * n / s.plies : 0.0; };
    // Move limits as in the EAS tool, from the average length of all won games of both runs.
    long winPlies = 0;
    for (const StyleStats* s : {&base, &prof})
        for (const Win& w : s->wins) winPlies += w.plies;
    const long winCount = static_cast<long>(base.wins.size() + prof.wins.size());
    const int avgWin = winCount ? static_cast<int>((winPlies + winCount / 2) / winCount) / 2 : 0;
    const int shortLimit = std::clamp(avgWin - 15, 30, 95);  // moves
    const int earlyLimit = std::max(avgWin / 2, 10);         // plies: the tool cuts the games there
    struct Eas {
        double sacs, early, shortWins, badDraws, winLength;
    };
    auto eas = [&](const StyleStats& s) {
        long plies = 0, sacs = 0, early = 0, shorts = 0;
        for (const Win& w : s.wins) {
            plies += w.plies;
            if (w.sacPly > 0) ++sacs;
            if (w.sacPly > 0 && w.sacPly <= earlyLimit + 8) ++early;
            if ((w.plies + 1) / 2 <= shortLimit) ++shorts;
        }
        const long wins = static_cast<long>(s.wins.size());
        return Eas{percent(sacs, wins), percent(early, sacs), percent(shorts, wins), percent(s.badDraws, 2L * (s.games - s.decisive)),
                   wins ? plies / 2.0 / wins : -1.0};
    };
    const Eas ea = eas(base), eb = eas(prof);
    const std::string earlyName = "Early sacs (by move " + std::to_string((earlyLimit + 1) / 2) + ", % of sac wins)";
    const std::string shortName = "Short wins (up to " + std::to_string(shortLimit) + " moves, %)";

    struct Row {
        std::string name;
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
        {"Wins with a sacrifice (%)", ea.sacs, eb.sacs, 1},
        {earlyName, ea.early, eb.early, 1},
        {shortName, ea.shortWins, eb.shortWins, 1},
        {"Bad draws (% of draws)", ea.badDraws, eb.badDraws, 1},
        {"Average length of won games (moves)", ea.winLength, eb.winLength, 1},
    };
    char head[160];
    std::snprintf(head, sizeof(head), "%-42s %10s %10s", "Style fingerprint", "default", std::filesystem::path(tok[1]).stem().string().substr(0, 10).c_str());
    out::line(head);
    for (const Row& r : rows) {
        char buf[160];
        std::snprintf(buf, sizeof(buf), "%-42s %10s %10s", r.name.c_str(), fmt(r.a, r.decimals).c_str(),
                      fmt(r.b, r.decimals).c_str());
        out::line(buf);
    }
    out::line(std::to_string(games) + " self-play games each, depth " + std::to_string(depth) + ", seed " +
              std::to_string(seed));
    return 0;
}

}  // namespace sice
