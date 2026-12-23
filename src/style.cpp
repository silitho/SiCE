// SiCE – tools: style numbers counted from games (SPEC EXT-52, EXT-76, EXT-86).
#include "style.h"

#include <algorithm>
#include <cstdio>
#include <cstdlib>

#include "output.h"

namespace sice {

namespace {

// Share in %, -1 (shown as "-") if there is nothing to count.
double percent(long n, long total) { return total ? 100.0 * n / total : -1.0; }

int fileOf(Square s) { return s.index() & 7; }
int rankOf(Square s) { return s.index() >> 3; }

}  // namespace

void StyleStats::countMove(const Position& pos, Move m, int lastCaptureSq) {
    ++moves;
    if (pos.givesCheck(m)) ++checks;
    if (m.typeOf() == Move::CASTLING) return;
    if (pos.isCapture(m)) {
        ++captures;
        if (m.to().index() == lastCaptureSq) ++recaptures;
    }
    if (!pos.seeGe(m, 0)) ++sacrifices;
    if (pos.movedPiece(m) == PieceType::PAWN) {
        const Color us = pos.sideToMove();
        const Square ek = pos.kingSq(~us);
        const int relRank = us == Color::WHITE ? rankOf(m.to()) : 7 - rankOf(m.to());
        if (relRank >= 4 && std::abs(fileOf(m.to()) - fileOf(ek)) <= 1) ++pawnStorm;
    }
}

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

bool isBadDraw(const GameMaterial& game, int side, bool endgame) {
    return firstSacrifice(game, side) == 0 && (!endgame || firstSacrifice(game, 1 - side) > 0);
}

void printStyleTable(const std::string& title, const std::string& nameA, const StyleStats& base,
                     const std::string& nameB, const StyleStats& prof, const std::string& unit) {
    auto fmt = [](double v, int decimals) {
        if (v < 0) return std::string("-");
        char buf[32];
        std::snprintf(buf, sizeof(buf), "%.*f", decimals, v);
        return std::string(buf);
    };
    auto per100 = [](long n, const StyleStats& s) { return s.moves ? 100.0 * n / s.moves : 0.0; };
    // Move limits as in the EAS tool, from the average length of all won games of both runs.
    long winPlies = 0;
    for (const StyleStats* s : {&base, &prof})
        for (const StyleWin& w : s->wins) winPlies += w.plies;
    const long winCount = static_cast<long>(base.wins.size() + prof.wins.size());
    const int avgWin = winCount ? static_cast<int>((winPlies + winCount / 2) / winCount) / 2 : 0;
    const int shortLimit = std::clamp(avgWin - 15, 30, 95);  // moves
    const int earlyLimit = std::max(avgWin / 2, 10);         // plies: the tool cuts the games there
    struct Eas {
        double sacs, early, shortWins, badDraws, winLength;
    };
    auto eas = [&](const StyleStats& s) {
        long plies = 0, sacs = 0, early = 0, shorts = 0;
        for (const StyleWin& w : s.wins) {
            plies += w.plies;
            if (w.sacPly > 0) ++sacs;
            if (w.sacPly > 0 && w.sacPly <= earlyLimit + 8) ++early;
            if ((w.plies + 1) / 2 <= shortLimit) ++shorts;
        }
        const long wins = static_cast<long>(s.wins.size());
        return Eas{percent(sacs, wins), percent(early, sacs), percent(shorts, wins), percent(s.badDraws, s.drawSides),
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
        {"Average game length (plies)", base.games ? double(base.plies) / base.games : -1.0,
         prof.games ? double(prof.plies) / prof.games : -1.0, 1},
        {"Draw rate (%)", percent(base.games - base.decisive, base.games),
         percent(prof.games - prof.decisive, prof.games), 1},
        {"Captures per 100 " + unit, per100(base.captures, base), per100(prof.captures, prof), 1},
        {"Exchanges (recaptures) per 100 " + unit, per100(base.recaptures, base), per100(prof.recaptures, prof), 1},
        {"Checks per 100 " + unit, per100(base.checks, base), per100(prof.checks, prof), 1},
        {"Pawn storm moves per 100 " + unit, per100(base.pawnStorm, base), per100(prof.pawnStorm, prof), 1},
        {"Sacrifices (SEE < 0) per 100 " + unit, per100(base.sacrifices, base), per100(prof.sacrifices, prof), 1},
        {"Castled (% of sides)", percent(base.castledSides, base.sides), percent(prof.castledSides, prof.sides), 1},
        {"Average castling move", base.castledSides ? base.castlePlySum / 2.0 / base.castledSides + 1 : 0.0,
         prof.castledSides ? prof.castlePlySum / 2.0 / prof.castledSides + 1 : 0.0, 1},
        {"Wins with a sacrifice (%)", ea.sacs, eb.sacs, 1},
        {earlyName, ea.early, eb.early, 1},
        {shortName, ea.shortWins, eb.shortWins, 1},
        {"Bad draws (% of draws)", ea.badDraws, eb.badDraws, 1},
        {"Average length of won games (moves)", ea.winLength, eb.winLength, 1},
    };
    char head[160];
    std::snprintf(head, sizeof(head), "%-42s %10s %10s", title.c_str(), nameA.substr(0, 10).c_str(),
                  nameB.substr(0, 10).c_str());
    out::line(head);
    for (const Row& r : rows) {
        char buf[160];
        std::snprintf(buf, sizeof(buf), "%-42s %10s %10s", r.name.c_str(), fmt(r.a, r.decimals).c_str(),
                      fmt(r.b, r.decimals).c_str());
        out::line(buf);
    }
}

}  // namespace sice
