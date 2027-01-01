// SiCE – layer 5: static evaluation, compatible with Rodent IV (eval.cpp, eval_pawn.cpp,
// commit 5760f47, GPL-3). Version 1 terms (SPEC EVL-02): material, piece-square tables,
// mobility, king safety, pawn structure, passed pawns and tempo; threats (PiecePressure) and
// space since EXT-34; outposts, lines, bishop, knight, king and central patterns and bishop
// pins since EXT-35; draw scaling and mating help (eval_draw.cpp) since EXT-36.
//
// Deviations from Rodent IV, both clear slips in the original code:
// - Rodent counts knight attacks on the king zone from the square index of the side (a1/b1)
//   instead of the knight's square; SiCE uses the knight's square.
// - Rodent builds the queen check squares as rookChecks & bishopChecks, which is always empty,
//   so Q_CHK and Q_CONTACT never score; SiCE uses rookChecks | bishopChecks.
// - Rodent shifts the PST weights from White's point of view, which breaks colour symmetry;
//   SiCE uses the side to move (SPEC EVL-04).
// - Rodent's outpost bonus measures the distance to the enemy king from square index sd (a1 or
//   b1) instead of the piece's square, which breaks colour symmetry; SiCE uses the piece's square.
// - Rodent's KRPKR third-rank defence tests the stronger king's absolute square (<= h5), which
//   only works for White; SiCE tests the square relative to the stronger side.
// - Rodent's mating help for Black uses the edge table of Black's own king instead of the
//   defending white king; SiCE uses the defending king for both colours.
// - Rodent's space term adds every square the opponent does not attack (space |= ~attacks)
//   instead of keeping only those squares (space &= ~attacks); SiCE keeps only those squares.
#include "evaluate.h"

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdlib>

#include "params.h"
#include "rodent_tables.h"

namespace sice {

namespace {

// Compile switches of the terms after version 1 (SPEC EXT-34 to EXT-36).
namespace feature {
constexpr bool Threats = true;      // FR-22, FR-26: threats and space
constexpr bool PieceTerms = true;   // FR-24: outposts, lines, bishop terms, patterns, pins
constexpr bool DrawScaling = true;  // FR-23, FR-42: draw factor and mating help
constexpr bool EndgameScaling = false;  // ME-183 (FR-150, SF11): opposite bishops with more material
                                        // and few pawns of the stronger side scale the endgame part; off: -4 +- 26 Elo
constexpr bool Complexity = true;   // FR-27: complexity (initiative) of the endgame value
constexpr bool Imbalance = false;   // FR-28: second-order imbalance (Stockfish 11 tables); off: -28 +- 31 Elo (ME-105)
constexpr bool LazyEval = true;      // ME-126: skip the expensive terms in clearly decided positions
constexpr int LazyMargin = 400;  // ME-185: base threshold of the lazy evaluation (centipawns)
constexpr bool RookEndgames = true;  // ME-292: passed pawns and kings in rook endgames; +19 +- 7 Elo
                                     // from such positions, +1 +- 3 Elo from normal openings
constexpr bool RookDraws = true;     // ME-455: draw factor of a rook and two pawns against a rook
constexpr bool MoreThreats = true;  // ME-309: pawn threats, squares contested by both sides, attacks on the queen;
                                    // +46 +- 18 Elo at 2,500 nodes per move, parameters tuned with and without them
constexpr bool SafeChecks = true;   // FR-25: extra king attack units for checks on undefended squares
}  // namespace feature

using U64 = std::uint64_t;

constexpr U64 FILE_A_BB = 0x0101010101010101ULL;
constexpr U64 FILE_H_BB = FILE_A_BB << 7;
constexpr U64 RANK_1_BB = 0xFFULL;
constexpr U64 CENTRAL_FILES = (FILE_A_BB << 2) | (FILE_A_BB << 3) | (FILE_A_BB << 4) | (FILE_A_BB << 5);
constexpr U64 KING_SIDE = (FILE_A_BB << 5) | (FILE_A_BB << 6) | (FILE_A_BB << 7);
constexpr U64 QUEEN_SIDE = FILE_A_BB | (FILE_A_BB << 1) | (FILE_A_BB << 2);

constexpr U64 bit(int sq) { return 1ULL << sq; }
constexpr U64 rankBB(int r) { return RANK_1_BB << (8 * r); }
constexpr int relRank(int r, int sd) { return sd == 0 ? r : 7 - r; }
constexpr U64 relRankBB(int sd, int r) { return rankBB(relRank(r, sd)); }
constexpr int relSq(int sq, int sd) { return sq ^ (sd * 56); }

// c3-f6 block (Rodent Mask.center).
constexpr U64 CENTER = ((rankBB(2) | rankBB(3) | rankBB(4) | rankBB(5)) &
                        ((FILE_A_BB << 2) | (FILE_A_BB << 3) | (FILE_A_BB << 4) | (FILE_A_BB << 5)));
constexpr U64 KS_CASTLE[2] = {bit(5) | bit(6) | bit(7) | bit(13) | bit(14) | bit(15),
                              bit(61) | bit(62) | bit(63) | bit(53) | bit(54) | bit(55)};
constexpr U64 QS_CASTLE[2] = {bit(0) | bit(1) | bit(2) | bit(8) | bit(9) | bit(10),
                              bit(56) | bit(57) | bit(58) | bit(48) | bit(49) | bit(50)};

// Bit helpers of chess-library (portable: GCC, Clang, MSVC).
inline int popcnt(U64 b) { return Bitboard(b).count(); }
inline int lsb(U64 b) { return Bitboard(b).lsb(); }
inline int popFirst(U64& b) {
    const int s = lsb(b);
    b &= b - 1;
    return s;
}
inline bool moreThanOne(U64 b) { return (b & (b - 1)) != 0; }
inline int fileOf(int sq) { return sq & 7; }
inline int rankOf(int sq) { return sq >> 3; }

inline U64 north(U64 b) { return b << 8; }
inline U64 south(U64 b) { return b >> 8; }
inline U64 east(U64 b) { return (b << 1) & ~FILE_A_BB; }
inline U64 west(U64 b) { return (b >> 1) & ~FILE_H_BB; }
inline U64 sideways(U64 b) { return east(b) | west(b); }
inline U64 fwd(U64 b, int sd) { return sd == 0 ? north(b) : south(b); }
inline U64 fillNorth(U64 b) {
    b |= b << 8;
    b |= b << 16;
    b |= b << 32;
    return b;
}
inline U64 fillSouth(U64 b) {
    b |= b >> 8;
    b |= b >> 16;
    b |= b >> 32;
    return b;
}
inline U64 frontSpan(U64 b, int sd) { return sd == 0 ? fillNorth(north(b)) : fillSouth(south(b)); }
inline U64 fileBB(int sq) { return FILE_A_BB << fileOf(sq); }

inline U64 pawnAttacksW(U64 p) { return ((p << 7) & ~FILE_H_BB) | ((p << 9) & ~FILE_A_BB); }
inline U64 pawnAttacksB(U64 p) { return ((p >> 9) & ~FILE_H_BB) | ((p >> 7) & ~FILE_A_BB); }
inline U64 pawnDoubleW(U64 p) { return ((p << 7) & ~FILE_H_BB) & ((p << 9) & ~FILE_A_BB); }
inline U64 pawnDoubleB(U64 p) { return ((p >> 9) & ~FILE_H_BB) & ((p >> 7) & ~FILE_A_BB); }

inline U64 knightAtt(int sq) { return chess::attacks::knight(Square(sq)).getBits(); }
inline U64 kingAtt(int sq) { return chess::attacks::king(Square(sq)).getBits(); }
inline U64 bishopAtt(int sq, U64 occ) { return chess::attacks::bishop(Square(sq), Bitboard(occ)).getBits(); }
inline U64 rookAtt(int sq, U64 occ) { return chess::attacks::rook(Square(sq), Bitboard(occ)).getBits(); }

inline int percent(int value, int pct) { return value * pct / 100; }
inline int taper(int mg, int eg, int phase) { return (mg * phase + eg * (24 - phase)) / 24; }

// Distance tables (Rodent cDistance).
struct Distances {
    int metric[64][64];  // Chebyshev
    int bonus[64][64];   // 14 - Manhattan
    int nTrop[64][64], bTrop[64][64], rTrop[64][64], qTrop[64][64];
    U64 passed[2][64], supported[2][64], adjacent[8];
    Distances() {
        using namespace rodent;
        for (int a = 0; a < 64; ++a)
            for (int b = 0; b < 64; ++b) {
                const int dr = std::abs(rankOf(a) - rankOf(b)), df = std::abs(fileOf(a) - fileOf(b));
                const int grid = dr + df;
                metric[a][b] = std::max(dr, df);
                bonus[a][b] = 14 - grid;
                qTrop[a][b] = qBonusMg[grid] + 7 * bonus[a][b];
                rTrop[a][b] = rBonusMg[grid];
                nTrop[a][b] = nBonusMg[grid];
                const int ulA = rankOf(a) + fileOf(a), ulB = rankOf(b) + fileOf(b);
                const int urA = rankOf(a) + 7 - fileOf(a), urB = rankOf(b) + 7 - fileOf(b);
                bTrop[a][b] = bBonusMg[std::abs(urA - urB)] + bBonusMg[std::abs(ulA - ulB)];
            }
        for (int f = 0; f < 8; ++f) {
            adjacent[f] = 0;
            if (f > 0) adjacent[f] |= FILE_A_BB << (f - 1);
            if (f < 7) adjacent[f] |= FILE_A_BB << (f + 1);
        }
        for (int sq = 0; sq < 64; ++sq) {
            supported[0][sq] = sideways(bit(sq));
            supported[0][sq] |= fillSouth(supported[0][sq]);
            supported[1][sq] = sideways(bit(sq));
            supported[1][sq] |= fillNorth(supported[1][sq]);
            passed[0][sq] = fillNorth(north(bit(sq)));
            passed[0][sq] |= sideways(passed[0][sq]);
            passed[1][sq] = fillSouth(south(bit(sq)));
            passed[1][sq] |= sideways(passed[1][sq]);
        }
    }
};
// Built during static initialisation (the Rodent tables it reads are constant-initialised), so
// the hot evaluation paths do not pay for the guard of a function-local static.
const Distances kDistances;
inline const Distances& dist() { return kDistances; }

std::atomic<int> gProgramSide{0};
std::atomic<int> gKnowledge{100};  // FR-121, see setEvalKnowledge

struct Board {
    U64 pcs[2][6];  // [side][P..K]
    U64 occ, own[2];
    int kingSq[2];
    int cnt[2][6];
    int stm;
    bool castleKs[2], castleQs[2];
};

void loadBoard(const Position& pos, Board& b) {
    for (int sd = 0; sd < 2; ++sd) {
        const Color c = sd == 0 ? Color::WHITE : Color::BLACK;
        for (int pt = 0; pt < 6; ++pt) {
            b.pcs[sd][pt] = pos.pieces(PieceType(static_cast<PieceType::underlying>(pt)), c).getBits();
            b.cnt[sd][pt] = popcnt(b.pcs[sd][pt]);
        }
        b.own[sd] = pos.us(c).getBits();
        b.kingSq[sd] = lsb(b.pcs[sd][5]);
    }
    b.occ = b.own[0] | b.own[1];
    b.stm = pos.sideToMove() == Color::WHITE ? 0 : 1;
    const auto cr = pos.board().castlingRights();
    using Side = chess::Board::CastlingRights::Side;
    for (int sd = 0; sd < 2; ++sd) {
        const Color c = sd == 0 ? Color::WHITE : Color::BLACK;
        b.castleKs[sd] = cr.has(c, Side::KING_SIDE);
        b.castleQs[sd] = cr.has(c, Side::QUEEN_SIDE);
    }
}

// Per-side accumulators of one evaluation (Rodent eData).
struct EData {
    int mg[T_NUM][2] = {};
    int eg[T_NUM][2] = {};
    U64 pawnTakes[2], twoPawnsTake[2], allAttacks[2], nbrqAttacks[2] = {0, 0};
    U64 nbrAttacks[2] = {0, 0};  // knights, bishops, rooks (Rodent GetNbrAttacks)
    U64 minorAttacks[2] = {0, 0}, bishopAttacks[2] = {0, 0}, rookAttacks[2] = {0, 0}, twiceAttacks[2] = {0, 0};  // ME-309
    U64 pawnCanTake[2] = {0, 0};  // squares the pawns can attack after advancing
    int att[2] = {0, 0};
    U64 knightAttacks[2] = {0, 0}, queenAttacks[2] = {0, 0};  // EXT-103
    int attackers[2] = {0, 0}, attackerWeight[2] = {0, 0};    // pieces that attack the king zone
    U64 kingLines[2] = {0, 0};                                 // rook and bishop lines from the enemy king
    U64 checks[2][4] = {};  // FR-25: squares from which knights, bishops, rooks, queens give check
    void add(EvalTerm t, int sd, int m, int e) {
        mg[t][sd] += m;
        eg[t][sd] += e;
    }
};

// ---------------------------------------------------------------------------------------------
// Pawn structure and pawn shelter (cached in the pawn hash)

void evalPawns(const Board& b, EData& e, int sd) {
    const EvalParams& P = evalParams;
    const Distances& D = dist();
    const int op = sd ^ 1;
    int massMg = 0, massEg = 0;
    U64 pawns = b.pcs[sd][0];
    while (pawns) {
        const int sq = popFirst(pawns);
        const U64 span = frontSpan(bit(sq), sd);
        const int unopposed = (span & b.pcs[op][0]) == 0;
        const bool phalanx = sideways(bit(sq)) & b.pcs[sd][0];
        const bool defended = bit(sq) & e.pawnTakes[sd];

        if (unopposed && (phalanx || defended) && popcnt(D.passed[sd][sq] & b.pcs[op][0]) == 1)
            e.add(T_PAWNS, sd, P.candMg[sd][rankOf(sq)], P.candEg[sd][rankOf(sq)]);  // candidate passer

        if (span & b.pcs[sd][0]) e.add(T_PAWNS, sd, P[DB_MID], P[DB_END]);  // doubled

        if (phalanx) {
            massMg += P.phalanxMg[sd][sq];
            massEg += P.phalanxEg[sd][sq];
        } else if (defended) {
            massMg += P.defendedMg[sd][sq];
            massEg += P.defendedEg[sd][sq];
        }

        if (!(D.adjacent[fileOf(sq)] & b.pcs[sd][0]))  // isolated
            e.add(T_PAWNS, sd, P[ISO_MG] + P[ISO_OF] * unopposed, P[ISO_EG]);
        else if (!(D.supported[sd][sq] & b.pcs[sd][0]))  // backward
            e.add(T_PAWNS, sd, P.backwardMg[fileOf(sq)] + P[BK_OPE] * unopposed, P[BK_END]);
    }
    e.add(T_PAWNS, sd, percent(massMg, P[W_MASS]), percent(massEg, P[W_MASS]));
}

int fileShelter(U64 ownPawns, int sd) {
    const EvalParams& P = evalParams;
    if (!ownPawns) return P[P_SH_NONE];
    static const EvalValue v[6] = {P_SH_2, P_SH_3, P_SH_4, P_SH_5, P_SH_6, P_SH_7};
    for (int r = 1; r <= 6; ++r)
        if (ownPawns & relRankBB(sd, r)) return P[v[r - 1]];
    return 0;
}

int fileStorm(U64 oppPawns, int sd) {
    const EvalParams& P = evalParams;
    if (!oppPawns) return P[P_ST_OPEN];
    if (oppPawns & relRankBB(sd, 2)) return P[P_ST_3];
    if (oppPawns & relRankBB(sd, 3)) return P[P_ST_4];
    if (oppPawns & relRankBB(sd, 4)) return P[P_ST_5];
    return 0;
}

// Penalty for the side at the receiving end of a pawn chain (Rodent EvaluateChains).
int evalChains(const Board& b, int sd) {
    const EvalParams& P = evalParams;
    const int op = sd ^ 1;
    const int ksq = b.kingSq[sd];
    const U64 own = b.pcs[sd][0], opp = b.pcs[op][0];
    auto SQ = [sd](int s) { return bit(relSq(s, sd)); };
    auto OWN = [&](int s) { return (own & SQ(s)) != 0; };
    auto OPP = [&](int s) { return (opp & SQ(s)) != 0; };
    auto both = [&](U64 bb, int s1, int s2) { return (bb & SQ(s1)) && (bb & SQ(s2)); };
    const int big = P[P_BIGCHAIN], small = P[P_SMALLCHAIN];
    enum { A4 = 24, A5 = 32, B3 = 17, B4 = 25, B5 = 33, C3 = 18, C4 = 26, C6 = 42, D3 = 19, D4 = 27, D5 = 35,
           D6 = 43, E3 = 20, E4 = 28, E5 = 36, E6 = 44, F3 = 21, F4 = 29, F5 = 37, F6 = 45, G3 = 22, G4 = 30,
           G5 = 38, H4 = 31, H5 = 39 };
    int r = 0;
    if (bit(ksq) & KS_CASTLE[sd]) {
        if (OPP(E4)) {
            if (both(opp, D5, C6)) r -= both(own, D4, E3) ? big : small;
            if (both(opp, D5, F3)) r -= OWN(E3) ? big : small;
        }
        if (OPP(E5)) {
            if (both(opp, F4, D6)) {
                if (OPP(H5)) r -= P[P_CS_EDGE];
                if (OPP(G5)) {
                    r -= P[P_CS1];
                    if (OPP(H4)) return P[P_CSFAIL];
                }
                if (OPP(G4)) r -= P[P_CS2];
                r -= both(own, E4, D5) ? big : small;
            }
            if (both(opp, G3, F4)) r -= OWN(F3) ? big : small;
        }
    }
    if (bit(ksq) & QS_CASTLE[sd]) {
        if (OPP(D4)) {
            if (both(opp, E5, F6)) r -= both(own, E4, D3) ? big : small;
            if (both(opp, F5, C3)) r -= OWN(D3) ? big : small;
        }
        if (OPP(D5)) {
            if (both(opp, C4, E6)) {
                if (OPP(A5)) r -= P[P_CS_EDGE];
                if (OPP(B5)) {
                    r -= P[P_CS1];
                    if (OPP(A4)) return P[P_CSFAIL];
                }
                if (OPP(B4)) r -= P[P_CS2];
                r -= both(own, E4, D5) ? big : small;
            }
            if (both(opp, B3, C4)) r -= OWN(C3) ? big : small;
        }
    }
    return r * P[W_CHAINS] / 100;
}

void evalKingShelter(const Board& b, EData& e, int sd) {
    const EvalParams& P = evalParams;
    const int sq = rodent::kRoot[b.kingSq[sd]];
    int shield = 0, storm = 0;
    auto doFile = [&](U64 file) {
        int shelter = fileShelter(file & b.pcs[sd][0], sd);
        if (b.pcs[sd][5] & file) shelter = shelter * 120 / 100;
        if (file & CENTRAL_FILES) shelter /= 2;
        shield += shelter;
        storm += fileStorm(file & b.pcs[sd ^ 1][0], sd);
    };
    const U64 kf = fileBB(sq);
    doFile(kf);
    if (east(kf)) doFile(east(kf));
    if (west(kf)) doFile(west(kf));
    e.add(T_KING, sd, P[W_SHIELD] * shield / 100 + P[W_STORM] * storm / 100, 0);
    e.add(T_KING, sd, evalChains(b, sd), 0);
}

void evalPawnStructure(const Board& b, EData& e) {
    const EvalParams& P = evalParams;
    evalPawns(b, e, 0);
    evalPawns(b, e, 1);
    evalKingShelter(b, e, 0);
    evalKingShelter(b, e, 1);

    // Centre binds (good) and wing binds (bad).
    enum { A1 = 0, A2 = 8, A7 = 48, A8 = 56, B3 = 17, B5 = 33, B4 = 25, B6 = 41, G3 = 22, G5 = 38, G4 = 30,
           G6 = 46, H1 = 7, H2 = 15, H7 = 55, H8 = 63, D3 = 19, E3 = 20, D4 = 27, E4 = 28, D5 = 35, E5 = 36,
           D6 = 43, E6 = 44 };
    int t = 0;
    for (int s : {D5, E5, D6, E6})
        if (e.twoPawnsTake[0] & bit(s)) t += P[P_BIND];
    if ((b.pcs[0][0] & bit(B3)) && (e.twoPawnsTake[0] & bit(B5))) t -= P[P_BADBIND];
    if ((b.pcs[0][0] & bit(G3)) && (e.twoPawnsTake[0] & bit(G5))) t -= P[P_BADBIND];
    e.add(T_PAWNS, 0, t, 0);
    int kt = 0;  // enemy pawn as a shield
    if ((b.pcs[0][5] & bit(H1)) && (b.pcs[1][0] & bit(H2))) kt += 75;
    if ((b.pcs[0][5] & bit(A1)) && (b.pcs[1][0] & bit(A2))) kt += 75;
    e.add(T_KING, 0, kt, 0);

    t = 0;
    for (int s : {D4, E4, D3, E3})
        if (e.twoPawnsTake[1] & bit(s)) t += P[P_BIND];
    if ((b.pcs[1][0] & bit(B6)) && (e.twoPawnsTake[1] & bit(B4))) t -= P[P_BADBIND];
    if ((b.pcs[1][0] & bit(G6)) && (e.twoPawnsTake[1] & bit(G4))) t -= P[P_BADBIND];
    e.add(T_PAWNS, 1, t, 0);
    kt = 0;
    if ((b.pcs[1][5] & bit(H8)) && (b.pcs[0][0] & bit(H7))) kt += 75;
    if ((b.pcs[1][5] & bit(A8)) && (b.pcs[0][0] & bit(A7))) kt += 75;
    e.add(T_KING, 1, kt, 0);

    // King on a wing without pawns.
    const U64 all = b.pcs[0][0] | b.pcs[1][0];
    if (all) {
        for (int sd = 0; sd < 2; ++sd) {
            if (!(all & KING_SIDE)) {
                const int v = rodent::pst_empty_ks[b.kingSq[sd]];
                e.add(T_KING, sd, v, v);
            }
            if (!(all & QUEEN_SIDE)) {
                const int v = rodent::pst_empty_qs[b.kingSq[sd]];
                e.add(T_KING, sd, v, v);
            }
        }
    }

    // Pawn islands (Texel).
    for (int sd = 0; sd < 2; ++sd) {
        const U64 files = fillSouth(b.pcs[sd][0]) & 0xFF;
        const int islands = popcnt(((~files) >> 1) & files);
        e.add(T_PAWNS, sd, -islands * P[P_ISL], -islands * P[P_ISL]);
    }
}

// ---------------------------------------------------------------------------------------------
// Pieces: mobility, king attack, tropism

void evalPieces(const Position& pos, const Board& b, EData& e, int sd, const int sideMob[2]) {
    const EvalParams& P = evalParams;
    const Distances& D = dist();
    const int op = sd ^ 1;
    const int kingSq = b.kingSq[op];
    const U64 kingZone = kingAtt(rodent::kRoot[kingSq]);
    int mobMg = 0, mobEg = 0, flatMg = 0, flatEg = 0, tropism = 0;
    // Accumulated in locals and written back at the end, so that the compiler can keep them in
    // registers instead of storing to EData after every piece.
    U64 twice = e.twiceAttacks[sd], minorAtt = 0;
    U64 allAtt = e.allAttacks[sd], nbrqAtt = e.nbrqAttacks[sd], nbrAtt = e.nbrAttacks[sd];
    U64 chk[4] = {e.checks[sd][0], e.checks[sd][1], e.checks[sd][2], e.checks[sd][3]};
    int att = e.att[sd];

    // Minor pieces of the defender in the king zone.
    static const int defenders[5] = {-5, 0, 3, 6, 9};
    const int cntDef = std::min(popcnt((b.pcs[op][1] | b.pcs[op][2]) & kingZone), 4);
    e.add(T_KING, op, defenders[cntDef], 0);

    const U64 safe = ~b.own[sd] & ~e.pawnTakes[op];
    const U64 nChecks = knightAtt(kingSq) & safe;
    const U64 bLines = bishopAtt(kingSq, b.occ), rLines = rookAtt(kingSq, b.occ);
    e.kingLines[sd] = bLines | rLines;
    const U64 bChecks = bLines & safe;
    const U64 rChecks = rLines & safe;
    const U64 qChecks = rChecks | bChecks;
    const U64 excluded = b.pcs[sd][0] | e.pawnTakes[op];
    int attackers = 0, attackerWeight = 0;
    auto zoneAttack = [&](U64 attack, EvalValue a1, EvalValue a2, int weight) {
        if (!attack) return;
        ++attackers;
        attackerWeight += weight;
        att += P[a1] * popcnt(attack & ~e.pawnTakes[op]);
        att += P[a2] * popcnt(attack & e.pawnTakes[op]);
    };

    // Piece terms (EXT-35): lines and outposts are summed and weighted with Lines and Outposts.
    auto pieceAdd = [&](int mg, int eg) {
        if (feature::PieceTerms) e.add(T_PIECES, sd, mg, eg);
    };
    int linesMg = 0, linesEg = 0, outpostMg = 0, outpostEg = 0, rooksOn7th = 0;
    const U64 home = sd == 0 ? rankBB(0) | rankBB(1) | rankBB(2) | rankBB(3) : rankBB(7) | rankBB(6) | rankBB(5) | rankBB(4);
    const U64 away = ~home;
    const U64 outpostMap = (relRankBB(sd, 3) | relRankBB(sd, 4) | relRankBB(sd, 5)) & ~FILE_A_BB & ~FILE_H_BB;
    auto reach = [&](U64 control, EvalValue mg, EvalValue eg) {  // a reachable outpost square
        if (control & ~e.pawnTakes[op] & ~e.pawnCanTake[op] & outpostMap) pieceAdd(P[mg], P[eg]);
    };
    auto shielded = [&](int sq, EvalValue mg, EvalValue eg) {  // own half, a pawn in front
        if ((bit(sq) & home) && (fwd(bit(sq), sd) & (b.pcs[0][0] | b.pcs[1][0]))) outpostMg += P[mg], outpostEg += P[eg];
    };
    auto outpost = [&](const int* table, int sq) {
        int tmp = table[relSq(sq, sd)];
        const int dst = D.metric[sq][kingSq];
        if (dst > 0) tmp += dst / 2;
        if (!tmp) return;
        int mul = 0;
        if (bit(sq) & ~e.pawnCanTake[op]) mul += 2;  // hole in the enemy pawn structure
        if (bit(sq) & e.pawnTakes[sd]) mul += 1;     // defended by a pawn
        if (bit(sq) & e.twoPawnsTake[sd]) mul += 1;  // defended by two pawns
        outpostMg += tmp * mul / 2;
        outpostEg += tmp * mul / 2;
    };

    U64 pcs = b.pcs[sd][1];
    while (pcs) {
        const int sq = popFirst(pcs);
        tropism += D.nTrop[sq][kingSq];
        const U64 control = knightAtt(sq) & ~b.own[sd];
        twice |= allAtt & knightAtt(sq);
        allAtt |= knightAtt(sq);
        minorAtt |= knightAtt(sq);
        e.knightAttacks[sd] |= knightAtt(sq);
        nbrqAtt |= control;
        nbrAtt |= control;
        if (!(control & ~e.pawnTakes[op] & away)) pieceAdd(P[N_OWH_MG], P[N_OWH_EG]);
        reach(control, N_REACH_MG, N_REACH_EG);
        shielded(sq, N_SH_MG, N_SH_EG);
        outpost(rodent::pstKnightOutpost, sq);
        if (control & nChecks) att += P[N_CHK];
        chk[0] |= control & nChecks;
        zoneAttack(knightAtt(sq) & kingZone, N_ATT1, N_ATT2, 8);
        const int cnt = popcnt(control & ~e.pawnTakes[op]);
        mobMg += rodent::n_mob_mg_decreasing[cnt];
        mobEg += rodent::n_mob_eg_decreasing[cnt];
        flatMg += rodent::n_flat_mg[cnt];
        flatEg += rodent::n_flat_eg[cnt];
    }

    pcs = b.pcs[sd][2];
    while (pcs) {
        const int sq = popFirst(pcs);
        tropism += D.bTrop[sq][kingSq];
        const U64 control = bishopAtt(sq, b.occ);
        nbrqAtt |= control;
        nbrAtt |= control;
        twice |= allAtt & control;
        allAtt |= control;
        minorAtt |= control;
        e.bishopAttacks[sd] |= control;
        if (!(control & away)) pieceAdd(P[B_OWH_MG], P[B_OWH_EG]);
        reach(control, B_REACH_MG, B_REACH_EG);
        shielded(sq, B_SH_MG, B_SH_EG);
        outpost(rodent::pstBishopOutpost, sq);
        if (north(bit(sq)) & b.pcs[sd][2]) pieceAdd(4, 4);  // bishops side by side
        if (east(bit(sq)) & b.pcs[sd][2]) pieceAdd(4, 4);
        {  // pawns on the bishop's square colour, central own pawns count twice
            constexpr U64 LIGHT = 0x55AA55AA55AA55AAULL;
            const U64 colour = (bit(sq) & LIGHT) ? LIGHT : ~LIGHT;
            const int own = popcnt(colour & b.pcs[sd][0]) - 4 + popcnt(colour & b.pcs[sd][0] & CENTER);
            const int opp = popcnt(colour & b.pcs[op][0]) - 4;
            const int v = P[B_OWN_P] * own + P[B_OPP_P] * opp;
            pieceAdd(v, v);
        }
        if (control & bChecks) att += P[B_CHK];
        chk[1] |= control & bChecks;
        // X-ray through own queens; the attack set only changes if one of them blocks a ray.
        const U64 xray = (control & b.pcs[sd][4]) ? bishopAtt(sq, b.occ ^ b.pcs[sd][4]) : control;
        zoneAttack(xray & kingZone, B_ATT1, B_ATT2, 5);
        const int cnt = popcnt(control & ~excluded);
        mobMg += rodent::b_mob_mg_decreasing[cnt];
        mobEg += rodent::b_mob_eg_decreasing[cnt];
        flatMg += rodent::b_flat_mg[cnt];
        flatEg += rodent::b_flat_eg[cnt];
    }

    pcs = b.pcs[sd][3];
    while (pcs) {
        const int sq = popFirst(pcs);
        tropism += D.rTrop[sq][kingSq];
        const U64 control = rookAtt(sq, b.occ);
        nbrqAtt |= control;
        nbrAtt |= control;
        e.rookAttacks[sd] |= control;
        twice |= allAtt & control;
        allAtt |= control;
        if (control & ~b.own[sd] & rChecks) att += P[R_CHK];
        chk[2] |= control & ~b.own[sd] & rChecks;
        const U64 file = fileBB(sq);
        if (file & b.pcs[op][4]) linesMg += P[ROQ_MG], linesEg += P[ROQ_EG];  // enemy queen on the file
        if (!(file & b.pcs[sd][0])) {
            if (!(file & b.pcs[op][0])) linesMg += P[ROF_MG], linesEg += P[ROF_EG];  // open file
            else if (file & b.pcs[op][0] & e.pawnTakes[op]) linesMg += P[RBH_MG], linesEg += P[RBH_EG];
            else linesMg += P[RGH_MG], linesEg += P[RGH_EG];  // half-open, undefended enemy pawn
        }
        if ((bit(sq) & relRankBB(sd, 6)) && ((b.pcs[op][0] & relRankBB(sd, 6)) || (b.pcs[op][5] & relRankBB(sd, 7)))) {
            linesMg += P[RSR_MG], linesEg += P[RSR_EG];  // 7th rank: pawns or the king cut off
            ++rooksOn7th;
        }
        const U64 straightOwn = b.pcs[sd][3] | b.pcs[sd][4];  // x-ray through own rooks and queens
        const U64 xray = (control & straightOwn) ? rookAtt(sq, b.occ ^ straightOwn) : control;
        zoneAttack(xray & kingZone, R_ATT1, R_ATT2, 4);
        const int cnt = popcnt(control & ~excluded);
        mobMg += rodent::r_mob_mg_decreasing[cnt];
        mobEg += rodent::r_mob_eg_decreasing[cnt];
        flatMg += rodent::r_flat_mg[cnt];
        flatEg += rodent::r_flat_eg[cnt];
    }

    pcs = b.pcs[sd][4];
    while (pcs) {
        const int sq = popFirst(pcs);
        tropism += D.qTrop[sq][kingSq];
        const U64 control = bishopAtt(sq, b.occ) | rookAtt(sq, b.occ);
        twice |= allAtt & control;
        allAtt |= control;
        nbrqAtt |= control;
        e.queenAttacks[sd] |= control;
        chk[3] |= control & qChecks & ~b.own[sd];
        if (control & qChecks) {
            att += P[Q_CHK];
            U64 contact = control & qChecks & kingAtt(kingSq);
            while (contact) {  // contact check that does not lose material
                const int to = popFirst(contact);
                if (pos.seeGe(Move::make<Move::NORMAL>(Square(sq), Square(to)), 0)) {
                    att += P[Q_CONTACT];
                    break;
                }
            }
        }
        if ((bit(sq) & relRankBB(sd, 6)) && ((b.pcs[op][0] & relRankBB(sd, 6)) || (b.pcs[op][5] & relRankBB(sd, 7))))
            linesMg += P[QSR_MG], linesEg += P[QSR_EG];
        const U64 diag = b.pcs[sd][2] | b.pcs[sd][4], straight = b.pcs[sd][3] | b.pcs[sd][4];
        const U64 xray =
            (control & (diag | straight)) ? bishopAtt(sq, b.occ ^ diag) | rookAtt(sq, b.occ ^ straight) : control;
        zoneAttack(xray & kingZone, Q_ATT1, Q_ATT2, 1);
        const int cnt = popcnt(control & ~excluded);
        mobMg += rodent::q_mob_mg_decreasing[cnt];
        mobEg += rodent::q_mob_eg_decreasing[cnt];
        flatMg += rodent::q_flat_mg[cnt];
        flatEg += rodent::q_flat_eg[cnt];
    }

    // Pawn mobility.
    U64 pawns = b.pcs[sd][0];
    while (pawns) {
        const int sq = popFirst(pawns);
        if (!(fwd(bit(sq), sd) & b.occ)) {
            e.add(T_MOBILITY, sd, P[P_MOB_MG], P[P_MOB_EG]);
            if (bit(sq) & CENTER) e.add(T_MOBILITY, sd, 2, 0);
        }
    }

    e.add(T_MOBILITY, sd, percent(sideMob[sd], mobMg), percent(sideMob[sd], mobEg));
    e.add(T_MOBILITY, sd, percent(P[W_FLAT], flatMg), percent(P[W_FLAT], flatEg));
    e.add(T_KING, sd, percent(P[W_TROPISM], tropism), 0);
    if (rooksOn7th > 1) linesMg += P[RS2_MG], linesEg += P[RS2_EG];
    pieceAdd(percent(P[W_LINES], linesMg), percent(P[W_LINES], linesEg));
    pieceAdd(percent(P[W_OUTPOSTS], outpostMg), percent(P[W_OUTPOSTS], outpostEg));
    e.allAttacks[sd] = allAtt;
    e.twiceAttacks[sd] = twice;
    e.minorAttacks[sd] = minorAtt;
    e.nbrqAttacks[sd] = nbrqAtt;
    e.nbrAttacks[sd] = nbrAtt;
    for (int i = 0; i < 4; ++i) e.checks[sd][i] = chk[i];
    e.att[sd] = att;
    e.attackers[sd] = attackers;
    e.attackerWeight[sd] = attackerWeight;
}

// Patterns (Rodent eval_patterns.cpp and EvalPin, EXT-35), all from fixed squares.
enum PatternSquare : int {
    A1 = 0, B1, C1, D1, E1, F1, G1, H1, A2, B2, C2, D2, E2, F2, G2, H2,
    A3, B3, C3, D3, E3, F3, G3, H3, A4, B4, C4, D4, E4, F4, G4, H4,
    A5, B5, C5, D5, E5, F5, G5, H5, A6, B6, C6, D6, E6, F6, G6, H6,
    A7, B7, C7, D7, E7, F7, G7, H7, A8, B8, C8, D8, E8, F8, G8, H8
};

void evalPatterns(const Board& b, EData& e) {
    const EvalParams& P = evalParams;
    auto on = [&](int sd, int pt, int sq) { return (b.pcs[sd][pt] & bit(sq)) != 0; };
    auto pawns = [&](int sd, int s1, int s2) { return on(sd, 0, s1) && on(sd, 0, s2); };
    auto pawns3 = [&](int sd, int s1, int s2, int s3) { return pawns(sd, s1, s2) && on(sd, 0, s3); };
    auto anyPawn = [&](int sd, int s1, int s2) { return on(sd, 0, s1) || on(sd, 0, s2); };
    auto add = [&](EvalTerm t, int sd, int mg, int eg) { e.add(t, sd, mg, eg); };

    // Bishops: trapped, blocked on the initial square, returned, fianchetto, blocked in the corner.
    auto onInitial = [&](int sd, int bSq, int pSq, int blockSq, U64 king) {
        if (!on(sd, 2, bSq)) return;
        if (on(sd, 0, pSq) && (bit(blockSq) & b.occ)) add(T_PIECES, sd, P[B_BLOCK], 0);
        if (b.pcs[sd][5] & king) add(T_PIECES, sd, P[B_RETURN], 0);
    };
    auto fianchetto = [&](int sd, int bsq, int psq, int s1, int s2, int obl, int b1, int b2, int b3, U64 kingMask) {
        if (!on(sd, 2, bsq)) return;
        if (on(sd, 0, psq) && anyPawn(sd, s1, s2)) add(T_PIECES, sd, P[B_FIANCH], P[B_FIANCH]);
        if (b.pcs[sd][5] & kingMask) add(T_PIECES, sd, P[B_KING], 0);
        if (on(sd, 0, obl)) add(T_PIECES, sd, P[B_BF_MG], P[B_BF_EG]);
        if (on(sd ^ 1, 0, b1) && anyPawn(sd ^ 1, b2, b3)) add(T_PIECES, sd, P[B_BADF], P[B_BADF]);
    };
    const int tA3 = P[B_TRAP_A3], tA2 = P[B_TRAP_A2];
    if (on(0, 2, A6) && on(1, 0, B5)) add(T_PIECES, 0, tA3, tA3);
    if (on(0, 2, A7) && on(1, 0, B6)) add(T_PIECES, 0, tA2, tA2);
    if (on(0, 2, B8) && on(1, 0, C7)) add(T_PIECES, 0, tA2, tA2);
    if (on(0, 2, H6) && on(1, 0, G5)) add(T_PIECES, 0, tA3, tA3);
    if (on(0, 2, H7) && on(1, 0, G6)) add(T_PIECES, 0, tA2, tA2);
    if (on(0, 2, G8) && on(1, 0, F7)) add(T_PIECES, 0, tA2, tA2);
    onInitial(0, C1, D2, D3, bit(B1) | bit(A1) | bit(A2));
    onInitial(0, F1, E2, E3, bit(G1) | bit(H1) | bit(H2));
    fianchetto(0, B2, B3, A2, C2, C3, D4, E5, C5, QS_CASTLE[0]);
    fianchetto(0, G2, G3, H2, F2, F3, E4, D5, F5, KS_CASTLE[0]);
    if (on(0, 2, H1) && on(0, 0, G2)) add(T_PIECES, 0, -20, -40);
    if (on(0, 2, A1) && on(0, 0, B2)) add(T_PIECES, 0, -20, -40);
    if (on(1, 2, A3) && on(0, 0, B4)) add(T_PIECES, 1, tA3, tA3);
    if (on(1, 2, A2) && on(0, 0, B3)) add(T_PIECES, 1, tA2, tA2);
    if (on(1, 2, B1) && on(0, 0, C2)) add(T_PIECES, 1, tA2, tA2);
    if (on(1, 2, H3) && on(0, 0, G4)) add(T_PIECES, 1, tA3, tA3);
    if (on(1, 2, H2) && on(0, 0, G3)) add(T_PIECES, 1, tA2, tA2);
    if (on(1, 2, G1) && on(0, 0, F2)) add(T_PIECES, 1, tA2, tA2);
    onInitial(1, C8, D7, D6, bit(B8) | bit(A8) | bit(A7));
    onInitial(1, F8, E7, E6, bit(G8) | bit(H8) | bit(H7));
    fianchetto(1, B7, B6, A7, C7, C6, D5, E4, C4, QS_CASTLE[1]);
    fianchetto(1, G7, G6, H7, F7, F6, E5, D4, F4, KS_CASTLE[1]);
    if (on(1, 2, H8) && on(1, 0, G7)) add(T_PIECES, 1, -20, -40);
    if (on(1, 2, A8) && on(1, 0, B7)) add(T_PIECES, 1, -20, -40);

    // Knights: trapped on a7/h7 (a2/h2), blocking the c-pawn.
    const int nt = P[N_TRAP];
    if (on(0, 1, A7) && pawns(1, A6, B7)) add(T_PIECES, 0, nt, nt);
    if (on(0, 1, H7) && pawns(1, H6, G7)) add(T_PIECES, 0, nt, nt);
    if (on(1, 1, A2) && pawns(0, A3, B2)) add(T_PIECES, 1, nt, nt);
    if (on(1, 1, H2) && pawns(0, H3, G2)) add(T_PIECES, 1, nt, nt);
    if (pawns(0, C2, D4) && on(0, 1, C3) && !on(0, 0, E4)) add(T_PIECES, 0, P[N_BLOCK], 0);
    if (pawns(1, C7, D5) && on(1, 1, C6) && !on(1, 0, E5)) add(T_PIECES, 1, P[N_BLOCK], 0);

    // King: no luft, rook blocked by the uncastled king, castling rights.
    for (int sd = 0; sd < 2; ++sd) {
        const int f = sd * 56;  // mirror ranks for Black
        if (!(b.pcs[sd][5] & relRankBB(sd, 0))) continue;
        const int lm = P[K_NO_LUFT_MG], le = P[K_NO_LUFT_EG];
        if (on(sd, 5, H1 ^ f) && pawns(sd, H2 ^ f, G2 ^ f)) add(T_KING, sd, lm, le);
        if (on(sd, 5, G1 ^ f) && pawns3(sd, H2 ^ f, G2 ^ f, F2 ^ f)) add(T_KING, sd, lm, le);
        if (on(sd, 5, A1 ^ f) && pawns(sd, A2 ^ f, B2 ^ f)) add(T_KING, sd, lm, le);
        if (on(sd, 5, B1 ^ f) && pawns3(sd, A2 ^ f, B2 ^ f, C2 ^ f)) add(T_KING, sd, lm, le);
        if ((b.pcs[sd][5] & (bit(F1 ^ f) | bit(G1 ^ f))) && (b.pcs[sd][3] & (bit(G1 ^ f) | bit(H1 ^ f) | bit(H2 ^ f))))
            add(T_KING, sd, P[R_BLOCK_MG], P[R_BLOCK_EG]);
        if ((b.pcs[sd][5] & (bit(B1 ^ f) | bit(C1 ^ f))) && (b.pcs[sd][3] & (bit(A1 ^ f) | bit(B1 ^ f) | bit(A2 ^ f))))
            add(T_KING, sd, P[R_BLOCK_MG], P[R_BLOCK_EG]);
        if (b.castleKs[sd]) add(T_KING, sd, P[K_CASTLE_KS], 0);
        else if (b.castleQs[sd]) add(T_KING, sd, P[K_CASTLE_QS], 0);
    }

    // Bishop pins of a knight in front of the king or queen (Rodent EvalPin).
    auto pin = [&](int c, int pinned0, int pinned1, int knight, int bish0, int bish1) {
        if (!on(c ^ 1, 1, knight)) return;
        if (!(on(c, 2, bish0) || (!(b.occ & bit(bish0)) && on(c, 2, bish1)))) return;
        if (on(c ^ 1, 5, pinned1) || on(c ^ 1, 4, pinned1)) add(T_PIECES, c, 10, 5);
        else if (!(b.occ & bit(pinned1)) && (on(c ^ 1, 5, pinned0) || on(c ^ 1, 4, pinned0))) add(T_PIECES, c, 10, 5);
    };
    pin(0, D8, E7, F6, G5, H4);
    pin(0, E8, D7, C6, B5, A4);
    pin(1, D1, E2, F3, G4, H5);
    pin(1, E1, D2, C3, B4, A5);
}

// Threats (Rodent EvaluateThreats, weight PiecePressure): hanging pieces (attacked and not
// defended, or attacked by a pawn), defended pieces attacked by a knight, bishop or rook, and
// pieces nobody attacks or defends. Space (weight Space, Stockfish idea): central squares
// controlled by one side only, scaled by the number of own minor pieces.
void evalThreats(const Board& b, EData& e, int sd) {
    const EvalParams& P = evalParams;
    const int op = sd ^ 1;
    static const int attOnHangingMg[6] = {0, 15, 15, 17, 25, 0};
    static const int attOnHangingEg[6] = {0, 23, 23, 25, 33, 0};
    static const int attOnDefendedMg[6] = {0, 8, 8, 10, 15, 0};
    static const int attOnDefendedEg[6] = {0, 12, 12, 14, 19, 0};
    static const int floatingPieceMg[6] = {0, 5, 5, 5, 5, 0};
    static const int floatingPieceEg[6] = {0, 9, 9, 9, 9, 0};

    U64 undefended = b.own[op];
    const U64 threatened = undefended & e.pawnTakes[sd];
    U64 defended = undefended & e.allAttacks[op];
    U64 hanging = undefended & ~e.pawnTakes[op];
    undefended &= ~e.allAttacks[sd] & ~e.allAttacks[op];
    hanging = (hanging | threatened) & e.allAttacks[sd];
    defended &= e.nbrAttacks[sd] & ~e.pawnTakes[sd];

    int mg = 0, eg = 0;
    for (int pt = 1; pt < 5; ++pt) {
        const U64 pcs = b.pcs[op][pt];
        const int h = popcnt(hanging & pcs), d = popcnt(defended & pcs), u = popcnt(undefended & pcs);
        mg += h * attOnHangingMg[pt] + d * attOnDefendedMg[pt] + u * floatingPieceMg[pt];
        eg += h * attOnHangingEg[pt] + d * attOnDefendedEg[pt] + u * floatingPieceEg[pt];
    }
    e.add(T_THREATS, sd, percent(P[W_THREATS], mg), percent(P[W_THREATS], eg));

    static constexpr U64 SPACE_MASK[2] = {CENTRAL_FILES & (rankBB(1) | rankBB(2) | rankBB(3) | rankBB(4)),
                                          CENTRAL_FILES & (rankBB(6) | rankBB(5) | rankBB(4) | rankBB(3))};
    if (P[W_SPACE] == 0) return;
    const U64 behind = sd == 0 ? fillSouth(b.pcs[0][0]) : fillNorth(b.pcs[1][0]);
    const int minors = b.cnt[sd][1] + b.cnt[sd][2];
    U64 space = SPACE_MASK[sd] & e.allAttacks[sd] & ~e.allAttacks[op];
    int spaceBonus = minors * popcnt(space) / 2;
    space |= behind;
    spaceBonus += minors * popcnt(space);
    e.add(T_SPACE, sd, percent(spaceBonus, P[W_SPACE]), 0);
}

// More threats (ME-309, SPEC EXT-96), after Stockfish 11: "strong" squares are defended by an enemy
// pawn, or twice while attacked only once; a "weak" piece is attacked and not on a strong square.
void evalMoreThreats(const Board& b, EData& e, int sd) {
    const int op = sd ^ 1;
    const U64 all = e.allAttacks[sd], opAll = e.allAttacks[op], twice = e.twiceAttacks[sd];
    const U64 pieces = b.own[op] & ~b.pcs[op][0] & ~b.pcs[op][5];
    const U64 strong = e.pawnTakes[op] | (e.twiceAttacks[op] & ~twice);
    const U64 weak = b.own[op] & ~b.pcs[op][5] & ~strong & all;  // a king in check is not hanging
    int mg = 0, eg = 0;
    auto score = [&](EvalValue m, EvalValue g, U64 set) {
        const int n = popcnt(set);
        mg += n * evalParams[m];
        eg += n * evalParams[g];
    };
    score(TH_HANG_MG, TH_HANG_EG, weak & (~opAll | (pieces & twice)));
    score(TH_MINOR_MG, TH_MINOR_EG, ((pieces & strong) | weak) & e.minorAttacks[sd] & (b.pcs[op][1] | b.pcs[op][2]));
    score(TH_RESTR_MG, TH_RESTR_EG, opAll & ~strong & all);
    const U64 safe = ~opAll | all;
    auto pawnHits = [&](U64 pawns) { return (sd == 0 ? pawnAttacksW(pawns) : pawnAttacksB(pawns)) & pieces; };
    score(TH_SAFEP_MG, TH_SAFEP_EG, pawnHits(b.pcs[sd][0] & safe));
    U64 push = fwd(b.pcs[sd][0], sd) & ~b.occ;
    push |= fwd(push & relRankBB(sd, 2), sd) & ~b.occ;
    score(TH_PUSH_MG, TH_PUSH_EG, pawnHits(push & ~e.pawnTakes[op] & safe));
    if (b.cnt[op][4] == 1) {  // squares from which a slider can attack the queen
        const int q = lsb(b.pcs[op][4]);
        const U64 hits = (e.bishopAttacks[sd] & bishopAtt(q, b.occ)) | (e.rookAttacks[sd] & rookAtt(q, b.occ));
        score(TH_QATT_MG, TH_QATT_EG, hits & ~b.own[sd] & ~strong & twice);
    }
    e.add(T_THREATS, sd, mg, eg);
}

// Threats by piece type and pins (ME-1050), after Stockfish 11. Pinned pieces stand alone between one of our
// sliders and their king or queen; a discovered attack needs a piece (no pawn) of our own there instead.
void evalPinsAndThreats(const Board& b, EData& e, int sd) {
    const int op = sd ^ 1;
    const U64 occ = b.occ, own = b.own[sd], opp = b.own[op];
    const U64 strong = e.pawnTakes[op] | (e.twiceAttacks[op] & ~e.twiceAttacks[sd]);
    const U64 weak = opp & ~b.pcs[op][5] & ~strong & e.allAttacks[sd];
    const U64 minors = b.pcs[op][1] | b.pcs[op][2], majors = b.pcs[op][3] | b.pcs[op][4];
    int mg = 0, eg = 0;
    auto score = [&](EvalValue m, EvalValue g, U64 set) {
        if (!set) return;
        const int n = popcnt(set);
        mg += n * evalParams[m];
        eg += n * evalParams[g];
    };
    score(TH_MMAJ_MG, TH_MMAJ_EG, majors & e.minorAttacks[sd]);
    score(TH_ROOK_MG, TH_ROOK_EG, e.rookAttacks[sd] & ((minors & weak) | b.pcs[op][4]));
    score(TH_KING_MG, TH_KING_EG, weak & kingAtt(b.kingSq[sd]));
    if (b.cnt[op][4] == 1) {  // safe squares from which a knight attacks the queen
        const U64 hits = e.knightAttacks[sd] & knightAtt(lsb(b.pcs[op][4]));
        score(TH_KNQ_MG, TH_KNQ_EG, hits & ~own & ~strong);
    }

    const U64 pieces = opp & ~b.pcs[op][0] & ~b.pcs[op][5];
    const U64 hanging = weak & pieces & (~e.allAttacks[op] | e.twiceAttacks[sd]);
    if (moreThanOne(hanging)) score(TH_HANG2_MG, TH_HANG2_EG, bit(0));
    if (hanging && b.stm == sd) score(TH_MOVE_MG, TH_MOVE_EG, bit(0));
    // Knight forks: a safe square that attacks at least two of rooks, queen and king.
    U64 jumps = e.knightAttacks[sd] & ~own & ~e.pawnTakes[op] &
                (~e.allAttacks[op] | (e.twiceAttacks[sd] & ~e.twiceAttacks[op]));
    while (jumps)
        if (moreThanOne(knightAtt(popFirst(jumps)) & (majors | b.pcs[op][5]))) {
            score(TH_FORK_MG, TH_FORK_EG, bit(0));
            break;
        }

    const U64 movers = own & ~b.pcs[sd][0];
    auto lines = [&](int target, U64 diagonal, U64 straight, bool king) {
        auto ray = [&](U64 snipers, auto attacks) {
            if (!(snipers & attacks(target, 0))) return;
            const U64 near = attacks(target, occ);
            U64 pinners = (near & pieces) ? attacks(target, occ ^ (near & pieces)) & ~near & snipers : 0;
            score(king ? PIN_KING_MG : PIN_QUEEN_MG, king ? PIN_KING_EG : PIN_QUEEN_EG, pinners);
            while (king && pinners) {  // the pinned piece is attacked by a pawn as well
                const U64 pinned = attacks(popFirst(pinners), occ) & near & pieces;
                score(PIN_HIT_MG, PIN_HIT_EG, pinned & e.pawnTakes[sd]);
            }
            if (near & movers) score(TH_DISC_MG, TH_DISC_EG, attacks(target, occ ^ (near & movers)) & ~near & snipers);
        };
        ray(diagonal, [](int sq, U64 o) { return bishopAtt(sq, o); });
        ray(straight, [](int sq, U64 o) { return rookAtt(sq, o); });
    };
    lines(b.kingSq[op], b.pcs[sd][2] | b.pcs[sd][4], b.pcs[sd][3] | b.pcs[sd][4], true);
    if (b.cnt[op][4] == 1) lines(lsb(b.pcs[op][4]), b.pcs[sd][2], b.pcs[sd][3], false);
    e.add(T_THREATS, sd, mg, eg);
}

// Squares around the king that count for flank attacks: its wing, the four central files for a central king.
constexpr U64 kingFlank(int file) {
    if (file < 3) return QUEEN_SIDE | (FILE_A_BB << 3);
    if (file > 4) return KING_SIDE | (FILE_A_BB << 4);
    return CENTRAL_FILES;
}

// King attack: Rodent's units plus further units after Stockfish 11 (SPEC EXT-47, EXT-103). The sum goes
// through the non-linear danger table; middlegame and endgame have their own weight.
void evalKingAttack(const Board& b, EData& e, int sd, const int sideAtt[2]) {
    const EvalParams& P = evalParams;
    const int op = sd ^ 1;
    const int ksq = b.kingSq[op];
    const bool queen = b.cnt[sd][4] != 0;
    if (!queen && P[KA_NOQ] == 0) return;
    const U64 kingMoves = kingAtt(ksq);
    const U64 kingZone = kingAtt(rodent::kRoot[ksq]);
    const U64 attacks = (e.pawnTakes[sd] | e.nbrqAttacks[sd]) & kingZone;
    const U64 defences = e.pawnTakes[op] | e.nbrqAttacks[op];
    int att = e.att[sd] + 5 * popcnt(attacks & ~defences) + P[KA_MANY] * e.attackers[sd] * e.attackerWeight[sd] / 16;

    if (feature::SafeChecks) {
        // Checks from squares the defender (including the king) does not cover at all: one bonus per
        // piece type, one more for a second square of a rook or queen. A smaller bonus for squares we attack
        // twice and only the king or queen defends, once. The other checks count per square.
        static constexpr EvalValue checkValue[4] = {KA_CHK_N, KA_CHK_B, KA_CHK_R, KA_CHK_Q};
        const U64 covered = defences | kingMoves;
        const U64 weak = e.twiceAttacks[sd] & ~e.twiceAttacks[op] & (kingMoves | e.queenAttacks[op]);
        U64 unsafe = 0;
        for (int t = 0; t < 4; ++t) {
            const U64 safe = e.checks[sd][t] & ~covered;
            if (safe) {
                att += P[checkValue[t]];
                if (t >= 2 && moreThanOne(safe)) att += P[KA_CHK2];
            } else if (e.checks[sd][t] & weak) {
                att += P[KA_CHKW];
            } else {
                unsafe |= e.checks[sd][t];
            }
        }
        att += P[KA_UNSAFE] * popcnt(unsafe);
    }

    const U64 flank = kingFlank(fileOf(ksq)) & ~(relRankBB(op, 5) | relRankBB(op, 6) | relRankBB(op, 7));
    const U64 flankAttacks = e.allAttacks[sd] & flank;
    att += P[KA_FLANK] * (popcnt(flankAttacks) + popcnt(flankAttacks & e.twiceAttacks[sd]));
    att += P[KA_FLDEF] * popcnt(e.allAttacks[op] & flank);
    if (!(e.knightAttacks[op] & kingMoves)) att += P[KA_NDEF];
    if (queen) att += P[KA_OPEN] * popcnt(e.kingLines[sd]) + P[KA_WALK] * relRank(rankOf(ksq), op);

    int v = percent(P.danger[std::clamp(att, 0, 511)], sideAtt[sd]);
    if (!queen) v = percent(v, P[KA_NOQ]);
    e.add(T_KING, sd, percent(v, P[KA_MG]), percent(v, P[KA_EG]));
}

// ---------------------------------------------------------------------------------------------
// Passed pawns

void evalPassers(const Board& b, EData& e, int sd) {
    const EvalParams& P = evalParams;
    const Distances& D = dist();
    const int op = sd ^ 1;
    int mgTotal = 0, egTotal = 0;
    U64 pawns = b.pcs[sd][0];
    while (pawns) {
        const int sq = popFirst(pawns);
        const U64 bb = bit(sq);
        const U64 stop = fwd(bb, sd);
        if (D.passed[sd][sq] & b.pcs[op][0]) continue;
        int mul = 100;
        if (bb & e.pawnTakes[sd]) mul += P[P_DEFMUL];
        if (stop & e.pawnTakes[sd]) mul += P[P_STOPMUL];
        if (stop & b.occ) mul -= P[P_BL_MUL];
        else if ((stop & e.allAttacks[sd]) && (stop & ~e.allAttacks[op])) mul += P[P_OURSTOP_MUL];
        else if ((stop & e.allAttacks[op]) && (stop & ~e.allAttacks[sd])) mul -= P[P_OPPSTOP_MUL];

        const int r = rankOf(sq);
        const int mgTemp = P.passedMg[sd][r];
        const int egBase = P.passedEg[sd][r];
        const int egTemp = egBase - (egBase * D.bonus[sq][b.kingSq[op]]) / 30 + (egBase * D.bonus[sq][b.kingSq[sd]]) / 90;
        mgTotal += percent(mgTemp, mul);
        egTotal += percent(egTemp, mul);

        // A pawn on the 7th rank that must be blocked by a major piece.
        if ((bb & relRankBB(sd, 6)) && (stop & (b.pcs[op][3] | b.pcs[op][4]))) e.add(T_PASSED, sd, 0, 100);
    }
    e.add(T_PASSED, sd, percent(mgTotal, P[W_PASSERS]), percent(egTotal, P[W_PASSERS]));
}

// Passed pawns the enemy king cannot catch in a pawn endgame (Rodent EvaluateUnstoppable).
void evalUnstoppable(const Board& b, EData& e) {
    const Distances& D = dist();
    int best[2] = {8, 8};
    for (int sd = 0; sd < 2; ++sd) {
        const int op = sd ^ 1;
        if (b.cnt[op][1] + b.cnt[op][2] + b.cnt[op][3] + b.cnt[op][4] != 0) continue;
        const int kingSq = b.kingSq[op];
        const int tempo = b.stm == op ? 1 : 0;
        U64 pawns = b.pcs[sd][0];
        while (pawns) {
            const int sq = popFirst(pawns);
            if (D.passed[sd][sq] & b.pcs[op][0]) continue;
            const int promSq = (sd == 0 ? 56 : 0) + fileOf(sq);
            int promDist = std::min(5, D.metric[sq][promSq]);
            if (promDist < D.metric[kingSq][promSq] - tempo) {
                if (frontSpan(bit(sq), sd) & b.pcs[sd][5]) ++promDist;
                best[sd] = std::min(best[sd], promDist);
            }
        }
    }
    if (best[0] < best[1] - 1) e.add(T_PASSED, 0, 0, 500);
    if (best[1] < best[0] - 1) e.add(T_PASSED, 1, 0, 500);
}

// Rook endgames (ME-292, SPEC EXT-94): only kings, pawns and one or two rooks on each side.
bool isRookEndgame(const Board& b) {
    return (b.cnt[0][3] == 1 || b.cnt[0][3] == 2) && b.cnt[0][3] == b.cnt[1][3] &&
           b.cnt[0][1] + b.cnt[0][2] + b.cnt[0][4] + b.cnt[1][1] + b.cnt[1][2] + b.cnt[1][4] == 0;
}

// Every passed pawn scores a bonus, more if the own king is closer to its promotion square than the
// enemy king and if it has a pawn on an adjacent file, less on the rook files. Enemy pawns attacked
// by the king score as well.
void evalRookEndgame(const Board& b, EData& e, int sd) {
    const EvalParams& P = evalParams;
    const Distances& D = dist();
    const int op = sd ^ 1;
    int v = P[RE_KATT] * popcnt(kingAtt(b.kingSq[sd]) & b.pcs[op][0]);
    U64 pawns = b.pcs[sd][0];
    while (pawns) {
        const int sq = popFirst(pawns);
        if (D.passed[sd][sq] & b.pcs[op][0]) continue;
        const int file = fileOf(sq), promSq = (sd == 0 ? 56 : 0) + file;
        v += P[RE_PASSED] + P[RE_KDIST] * (D.metric[b.kingSq[op]][promSq] - D.metric[b.kingSq[sd]][promSq]);
        if (sideways(fileBB(sq)) & b.pcs[sd][0]) v += P[RE_CONN];
        if (file == 0 || file == 7) v += P[RE_RPAWN];
    }
    e.add(T_PASSED, sd, 0, v);
}

// ---------------------------------------------------------------------------------------------

std::uint64_t mix(std::uint64_t x) {
    x += 0x9E3779B97F4A7C15ULL;
    x = (x ^ (x >> 30)) * 0xBF58476D1CE4E5B9ULL;
    x = (x ^ (x >> 27)) * 0x94D049BB133111EBULL;
    return x ^ (x >> 31);
}

std::uint64_t pawnKey(const Board& b) {
    return mix(b.pcs[0][0]) ^ mix(b.pcs[1][0] ^ 0x5555555555555555ULL) ^
           mix(static_cast<std::uint64_t>(b.kingSq[0] * 64 + b.kingSq[1]) + 0x1234567ULL);
}

// Material hash key (FR-151): 6 bits per piece count, so that any legal or odd FEN is unique, the
// program side in bit 60 and bit 63 always set, so that no key equals an empty entry.
std::uint64_t materialKey(const Board& b, int prog) {
    std::uint64_t k = (1ULL << 63) | (static_cast<std::uint64_t>(prog) << 60);
    for (int sd = 0; sd < 2; ++sd)
        for (int pt = 0; pt < 5; ++pt) k |= static_cast<std::uint64_t>(b.cnt[sd][pt]) << (6 * (5 * sd + pt));
    return k;
}

constexpr std::size_t PAWN_HASH_SIZE = 1 << 14;
constexpr std::size_t MATERIAL_HASH_SIZE = 1 << 12;
constexpr std::size_t EVAL_HASH_SIZE = 1 << 15;

// ---------------------------------------------------------------------------------------------
// Draw scaling and mating help (Rodent eval_draw.cpp, EXT-36)

constexpr U64 LIGHT_SQ = 0x55AA55AA55AA55AAULL;
constexpr U64 KING_BLOCK_H[2] = {bit(63) | bit(55) | bit(62) | bit(54), bit(7) | bit(15) | bit(6) | bit(14)};
constexpr U64 KING_BLOCK_A[2] = {bit(56) | bit(48) | bit(57) | bit(49), bit(0) | bit(8) | bit(1) | bit(9)};

constexpr int kingEdgeTable[64] = {
    -72, -48, -36, -24, -24, -36, -48, -72, -48, -24, -12, 0,   0,   -12, -24, -48,
    -36, -12, 0,   12,  12,  0,   -12, -36, -24, 0,   12,  24,  24,  12,  0,   -24,
    -24, 0,   12,  24,  24,  12,  0,   -24, -36, -12, 0,   12,  12,  0,   -12, -36,
    -48, -24, -12, 0,   0,   -12, -24, -48, -72, -48, -36, -24, -24, -36, -48, -72};
// KBNK: the defending king's square for a bishop on dark (BN_wb) or light squares (BN_bb).
constexpr int BN_wb[64] = {0,   0,   15,  30,  45,  60,  85,  100, 0,   15,  30,  45,  60,  85,  100, 85,
                           15,  30,  45,  60,  85,  100, 85,  60,  30,  45,  60,  85,  100, 85,  60,  45,
                           45,  60,  85,  100, 85,  60,  45,  30,  60,  85,  100, 85,  60,  45,  30,  15,
                           85,  100, 85,  60,  45,  30,  15,  0,   100, 85,  60,  45,  30,  15,  0,   0};
constexpr int BN_bb[64] = {100, 85,  60,  45,  30,  15,  0,   0,   85,  100, 85,  60,  45,  30,  15,  0,
                           60,  85,  100, 85,  60,  45,  30,  15,  45,  60,  85,  100, 85,  60,  45,  30,
                           30,  45,  60,  85,  100, 85,  60,  45,  15,  30,  45,  60,  85,  100, 85,  60,
                           0,   15,  30,  45,  60,  85,  100, 85,  0,   0,   15,  30,  45,  60,  85,  100};

inline U64 relBit(int sq, int sd) { return bit(relSq(sq, sd)); }

// True if side bishSide has no bishop on the colour of square sq.
bool notOnBishopColour(const Board& b, int bishSide, int sq) {
    const U64 bishops = b.pcs[bishSide][2];
    if (!(bishops & LIGHT_SQ) && (bit(sq) & LIGHT_SQ)) return true;
    if (!(bishops & ~LIGHT_SQ) && (bit(sq) & ~LIGHT_SQ)) return true;
    return false;
}

bool differentBishops(const Board& b) {
    if ((LIGHT_SQ & b.pcs[0][2]) && (~LIGHT_SQ & b.pcs[1][2])) return true;
    if ((~LIGHT_SQ & b.pcs[0][2]) && (LIGHT_SQ & b.pcs[1][2])) return true;
    return false;
}

// Queen against a rook or bishop pawn on the 7th (ME-571, EXT-36): a draw if the stronger king is too far
// away and the defending king supports the pawn. Squares below are for a pawn on a2 or c2; the rules come
// from all positions with this material and hold in more than 99% of the positions they cover.
int scaleKQKP(const Board& b, int sd, int op) {
    int pawn = relSq(lsb(b.pcs[op][0]), sd), king = relSq(b.kingSq[op], sd), strong = relSq(b.kingSq[sd], sd);
    if (rankOf(pawn) != 1) return 64;
    if (fileOf(pawn) > 3) pawn ^= 7, king ^= 7, strong ^= 7;
    const bool rookPawn = fileOf(pawn) == 0;
    if (!rookPawn && fileOf(pawn) != 2) return 64;
    const Distances& D = dist();
    const int kingFile = fileOf(king), distance = D.metric[strong][pawn];
    const bool tooFar = rookPawn        ? rankOf(strong) >= 5 || fileOf(strong) >= 5
                        : kingFile <= 1 ? distance >= 4
                                        : distance >= 5 || (rankOf(strong) >= 5 && kingFile != 2);
    if (!tooFar) return 64;
    const bool homeRanks = rankOf(king) <= 1;
    if (homeRanks && (rookPawn ? kingFile == 1 : kingFile >= 1 && kingFile <= 3)) return 0;  // b1, b2; b1 to d2
    // Elsewhere the queen must not control the promotion square or win the pawn.
    const int pawnSq = lsb(b.pcs[op][0]), queen = lsb(b.pcs[sd][4]);
    const U64 attacks = bishopAtt(queen, b.occ) | rookAtt(queen, b.occ);
    const U64 promotion = bit(sd == 0 ? pawnSq - 8 : pawnSq + 8);
    if ((attacks | bit(queen)) & promotion) return 64;
    const bool adjacent = D.metric[king][pawn] == 1;
    if (b.stm == op && adjacent) return 0;  // the pawn promotes
    if ((attacks & bit(pawnSq)) && !adjacent) return 64;
    if (rookPawn) return homeRanks && kingFile == 2 ? 0 : 64;                    // c1, c2
    return king == C3 || (homeRanks && (kingFile == 0 || kingFile == 4)) ? 0 : 64;  // c3, a1, a2, e1, e2
}

int scaleKRPKR(const Board& b, int sd, int op) {
    const U64 pawns = b.pcs[sd][0], rooks = b.pcs[sd][3], oppRooks = b.pcs[op][3], oppKing = b.pcs[op][5];
    if ((relBit(A7, sd) & pawns) && (relBit(A8, sd) & rooks) && (FILE_A_BB & oppRooks) &&
        ((relBit(H7, sd) & oppKing) || (relBit(G7, sd) & oppKing)))
        return 0;
    if ((relBit(H7, sd) & pawns) && (relBit(H8, sd) & rooks) && (FILE_H_BB & oppRooks) &&
        ((relBit(A7, sd) & oppKing) || (relBit(B7, sd) & oppKing)))
        return 0;
    const Distances& D = dist();
    const U64 span = frontSpan(pawns, sd);
    const int promSq = lsb(relRankBB(sd, 7) & span);
    const int strongKing = b.kingSq[sd], weakKing = b.kingSq[op];
    const int strongPawn = lsb(pawns), weakRook = lsb(oppRooks);
    const int tempo = b.stm == sd ? 1 : 0;
    const U64 home = relRankBB(sd, 0) | relRankBB(sd, 1) | relRankBB(sd, 2) | relRankBB(sd, 3);
    const U64 safeZone = home ^ relRankBB(sd, 4);
    if (pawns & safeZone) {
        if ((fwd(pawns, sd) & oppKing) && D.metric[strongKing][strongPawn] - tempo >= 2 &&
            D.metric[strongKing][weakRook] - tempo >= 2)
            return 0;  // the weaker king blocks the pawn
        if (D.metric[weakKing][promSq] <= 1 && relSq(strongKing, sd) <= H5 && (oppRooks & relRankBB(sd, 5)))
            return 0;  // third-rank defence
    } else if ((pawns & relRankBB(sd, 5)) && D.metric[weakKing][promSq] <= 1 &&
               ((b.pcs[sd][5] & safeZone) || (!tempo && (b.pcs[sd][5] & relRankBB(sd, 5)))) &&
               (oppRooks & relRankBB(sd, 0))) {
        return 0;  // pawn on the 6th, checks from behind
    }
    if (oppKing & span) return 32;  // defending king on the pawn's path
    return 64;
}

// True if the king of side op stands ahead of the pawn of side sd, on its file or an adjacent one.
bool kingAhead(const Board& b, int pawn, int sd, int op) {
    return std::abs(fileOf(b.kingSq[op]) - fileOf(pawn)) <= 1 &&
           rankOf(relSq(b.kingSq[op], sd)) > rankOf(relSq(pawn, sd));
}

// Rook and two pawns against a rook (ME-455, SPEC EXT-101). Shares of draws in the tablebases, positions
// from games: doubled pawns 97%; one file between the pawns and the defending king ahead of one of them
// 83%; both rook pawns and the king ahead of one 84%. Connected pawns and pawns further apart mostly win
// and keep the full value. Stronger factors lost up to 12 Elo in matches from rook endgames.
int scaleKRPPKR(const Board& b, int sd, int op) {
    U64 pawns = b.pcs[sd][0];
    const int p1 = popFirst(pawns), p2 = popFirst(pawns);
    const int gap = std::abs(fileOf(p1) - fileOf(p2));
    if (gap == 0) return 16;
    if ((gap == 2 || gap == 7) && (kingAhead(b, p1, sd, op) || kingAhead(b, p2, sd, op))) return 48;
    return 64;
}

// Draw factor (0..64) for the stronger side sd (Rodent GetDrawFactor).
// Complexity (FR-27, SPEC EXT-38), after Stockfish 11 "initiative", converted to centipawns:
// pawns, passed pawns, pawns on both wings, the kings' distance and an advanced king make a won
// endgame more winnable; a pawnless or blocked position makes it less so. The correction has the
// sign of the endgame value and never changes that sign.
int complexity(const Board& b, int eg) {
    const U64 wp = b.pcs[0][0], bp = b.pcs[1][0], pawns = wp | bp;
    int passed = 0;
    for (int sd = 0; sd < 2; ++sd) {
        U64 own = b.pcs[sd][0];
        const U64 opp = b.pcs[sd ^ 1][0];
        while (own) {
            const int sq = popFirst(own);
            if (!(dist().passed[sd][sq] & opp)) ++passed;  // own and adjacent files ahead
        }
    }
    const U64 queenSide = 0x0F0F0F0F0F0F0F0FULL, kingSide = 0xF0F0F0F0F0F0F0F0ULL;
    const bool bothFlanks = (pawns & queenSide) && (pawns & kingSide);
    const int wk = b.kingSq[0], bk = b.kingSq[1];
    const int outflanking = std::abs((wk & 7) - (bk & 7)) - std::abs((wk >> 3) - (bk >> 3));
    const bool infiltration = (wk >> 3) > 3 || (bk >> 3) < 4;
    const bool noPieces = (b.occ & ~pawns & ~b.pcs[0][5] & ~b.pcs[1][5]) == 0;
    const bool almostUnwinnable = passed == 0 && outflanking < 0 && !bothFlanks;
    const int c = 4 * passed + 5 * popcnt(pawns) + 4 * outflanking + 6 * bothFlanks + 7 * infiltration +
                  24 * noPieces - 20 * almostUnwinnable - 52;
    const int sign = (eg > 0) - (eg < 0);
    return sign * std::max(c, -std::abs(eg));
}

// Closedness (FR-152, SPEC EXT-91), after Ethereal: 0 (open) to 8 (closed) from the number of pawns,
// the pawns blocked by an enemy pawn and the files without pawns.
int closedness(const Board& b) {
    const U64 pawns = b.pcs[0][0] | b.pcs[1][0];
    const int rammed = popcnt(north(b.pcs[0][0]) & b.pcs[1][0]);
    const int openFiles = 8 - popcnt(fillSouth(pawns) & 0xFF);
    return std::clamp((popcnt(pawns) + 3 * rammed - 4 * openFiles) / 3, 0, 8);
}

// Knights gain and rooks lose value the more closed the position is: centipawns per piece and level.
// Level 1 is neutral (fitted), so that the piece values keep their meaning.
void evalClosedness(const Board& b, EData& e) {
    const int knights = b.cnt[0][1] - b.cnt[1][1], rooks = b.cnt[0][3] - b.cnt[1][3];
    if (!knights && !rooks) return;
    const EvalParams& P = evalParams;
    const int level = closedness(b) - 1;
    e.add(T_PIECES, 0, level * (knights * P[N_CLOSED_MG] + rooks * P[R_CLOSED_MG]),
          level * (knights * P[N_CLOSED_EG] + rooks * P[R_CLOSED_EG]));
}

int drawFactor(const Board& b, int sd, int phase) {
    const int op = sd ^ 1;
    const int(&c)[2][6] = b.cnt;
    const U64 pawns = b.pcs[sd][0];
    if (phase < 2 && !pawns) return 0;  // KK, KmK, KmKp, KmKpp
    if (phase == 0) {                   // pawns only: rook pawn and the defending king in front
        if (c[op][0] == 0) {
            if (pawns == (pawns & FILE_H_BB) && (b.pcs[op][5] & KING_BLOCK_H[sd])) return 0;
            if (pawns == (pawns & FILE_A_BB) && (b.pcs[op][5] & KING_BLOCK_A[sd])) return 0;
        }
        return 64;
    }
    if (phase == 1) {
        if (c[sd][2] == 1) {  // KBPK: wrong bishop with rook pawns
            if (pawns == (pawns & FILE_H_BB) && notOnBishopColour(b, sd, relSq(H8, sd)) &&
                (b.pcs[op][5] & KING_BLOCK_H[sd]))
                return 0;
            if (pawns == (pawns & FILE_A_BB) && notOnBishopColour(b, sd, relSq(A8, sd)) &&
                (b.pcs[op][5] & KING_BLOCK_A[sd]))
                return 0;
            return 64;
        }
        if (c[sd][1] == 1) {  // KNPK: king in front of a rook pawn on the 7th
            if (c[sd][0] == 1 && c[op][0] == 0) {
                if ((relBit(A7, sd) & pawns) && (relBit(A8, sd) & b.pcs[op][5])) return 0;
                if ((relBit(H7, sd) & pawns) && (relBit(H8, sd) & b.pcs[op][5])) return 0;
            }
            return 64;
        }
    }
    if (phase == 2) {
        if (c[sd][1] == 2 && c[sd][0] == 0) return c[op][0] == 0 ? 0 : 8;  // KNNK(m)(p)
        if (c[sd][2] == 2 && c[sd][0] == 0 &&
            (moreThanOne(b.pcs[sd][2] & LIGHT_SQ) || moreThanOne(b.pcs[sd][2] & ~LIGHT_SQ)))
            return 0;  // KBBK with bishops on one colour
        if (c[sd][2] == 1 && c[op][2] + c[op][1] == 1 && c[sd][0] == 1 && c[op][0] == 0 &&
            (bit(b.kingSq[op]) & frontSpan(pawns, sd)) && notOnBishopColour(b, sd, b.kingSq[op]))
            return 0;  // KBPKm, the king blocks the pawn
        if (c[sd][2] == 1 && c[op][2] == 1 && differentBishops(b)) {
            const U64 home = relRankBB(sd, 0) | relRankBB(sd, 1) | relRankBB(sd, 2) | relRankBB(sd, 3);
            if ((home & pawns) && c[sd][0] == 1 && c[op][0] == 0) return 8;  // KBPKB, opposite bishops
            return 32;                                                         // opposite bishops
        }
    }
    if (phase == 3 && c[sd][0] == 0) {
        if (c[sd][3] == 1 && c[op][2] + c[op][1] == 1) return 16;                      // KRKm(p)
        if (c[sd][2] + c[sd][1] == 2 && c[op][2] == 1) return 8;                       // KmmKB(p)
        if (c[sd][2] == 1 && c[sd][1] == 1 && c[op][2] + c[op][1] == 1) return 8;      // KBNKm(p)
    }
    if (phase == 4 && c[sd][4] == 1 && c[sd][0] == 0 && c[op][0] == 1) return scaleKQKP(b, sd, op);  // KQKP
    if (phase == 4 && c[sd][3] == 1 && c[op][3] == 1) {
        if (c[sd][0] == 0 && c[op][0] == 0) return 8;                  // KRKR
        if (c[sd][0] == 1 && c[op][0] == 0) return scaleKRPKR(b, sd, op);  // KRPKR
        if (feature::RookDraws && c[sd][0] == 2 && c[op][0] == 0) return scaleKRPPKR(b, sd, op);
    }
    if (phase == 5 && c[sd][0] == 0 && c[sd][3] == 1 && c[sd][2] + c[sd][1] == 1 && c[op][3] == 1) return 16;
    if (phase == 6 && c[sd][4] == 1 && c[op][3] == 1 && c[sd][0] == 0) {  // KQKRP fortress
        U64 defended = b.pcs[op][0] & relRankBB(sd, 6) & kingAtt(b.kingSq[op]);
        const U64 control = op == 0 ? pawnAttacksW(defended) : pawnAttacksB(defended);
        return (b.pcs[op][3] & control) ? 8 : 64;
    }
    if (phase == 7 && c[sd][0] == 0 && c[sd][3] == 2 && c[op][2] + c[op][1] == 1 && c[op][3] == 1) return 16;
    if (phase == 9 && c[sd][0] == 0) {
        if (c[sd][3] == 2 && c[sd][2] + c[sd][1] == 1 && c[op][3] == 2) return 16;  // KRRmKRR(p)
        if (c[sd][4] == 1 && c[sd][2] + c[sd][1] == 1 && c[op][4] == 1) return 16;  // KQmKQ(p)
    }
    return 64;
}

// Endgame scaling from Stockfish 11 (ME-183, FR-150), used where the Rodent draw factor sees
// nothing special (64). Opposite-coloured bishops: 16 + 4 per passed pawn if only the bishops are
// left, otherwise 22 + 3 per piece of the stronger side (king and pawns included). Otherwise
// min(64, 36 + 7 per pawn of the stronger side). Stockfish scales only the endgame value, so the
// factor is blended towards 64 with the game phase (0 = endgame .. 24 = opening).
int endgameScale(const Board& b, int sd, int phase) {
    const Distances& D = dist();
    const int(&c)[2][6] = b.cnt;
    int sf;
    if (c[0][2] == 1 && c[1][2] == 1 && differentBishops(b)) {
        const bool onlyBishops = c[0][1] + c[0][3] + c[0][4] + c[1][1] + c[1][3] + c[1][4] == 0;
        if (onlyBishops) {
            int passed = 0;
            for (int side = 0; side < 2; ++side) {
                U64 own = b.pcs[side][0];
                while (own) {
                    const int sq = popFirst(own);
                    if (!(D.passed[side][sq] & b.pcs[side ^ 1][0])) ++passed;
                }
            }
            sf = 16 + 4 * passed;
        } else {
            int pieces = 1;  // the king
            for (int pt = 0; pt < 5; ++pt) pieces += c[sd][pt];
            sf = 22 + 3 * pieces;
        }
    } else {
        sf = 36 + 7 * c[sd][0];
    }
    sf = std::min(sf, 64);
    const int ph = std::min(phase, 24);
    return 64 - (64 - sf) * (24 - ph) / 24;
}

// Mating help (Rodent CheckmateHelper), White's view: drive the bare or nearly bare king to
// the edge and towards the own king; KBNK to a corner of the bishop's colour.
int matingHelp(const Board& b, int phase) {
    const Distances& D = dist();
    const int(&c)[2][6] = b.cnt;
    const int wk = b.kingSq[0], bk = b.kingSq[1];
    if (c[0][4] > 0 && c[0][0] == 0 && c[1][4] == 0 && c[1][0] == 0 && c[1][3] + c[1][2] + c[1][1] <= 1)
        return 200 + 10 * D.bonus[wk][bk] - kingEdgeTable[bk];
    if (c[1][4] > 0 && c[1][0] == 0 && c[0][4] == 0 && c[0][0] == 0 && c[0][3] + c[0][2] + c[0][1] <= 1)
        return -200 - 10 * D.bonus[wk][bk] + kingEdgeTable[wk];
    int result = 0;
    if (c[1][0] + c[1][1] + c[1][2] + c[1][3] + c[1][4] == 0 && (c[0][4] + c[0][3] > 0 || c[0][2] > 1))
        result += 200 + 10 * D.bonus[wk][bk] - kingEdgeTable[bk];
    if (c[0][0] + c[0][1] + c[0][2] + c[0][3] + c[0][4] == 0 && (c[1][4] + c[1][3] > 0 || c[1][2] > 1))
        result -= 200 + 10 * D.bonus[wk][bk] - kingEdgeTable[wk];
    if (c[0][0] == 0 && c[1][0] == 0 && phase == 2) {
        if (c[0][2] == 1 && c[0][1] == 1) result -= 2 * ((b.pcs[0][2] & LIGHT_SQ) ? BN_bb[bk] : BN_wb[bk]);
        if (c[1][2] == 1 && c[1][1] == 1) result += 2 * ((b.pcs[1][2] & LIGHT_SQ) ? BN_bb[wk] : BN_wb[wk]);
    }
    return result;
}

// Dynamism (FR-153, SPEC EXT-77): the terms that depend on piece activity and initiative. Material,
// piece-square tables, pawns, passed pawns, piece patterns and endgame knowledge are static.
constexpr EvalTerm DYNAMIC_TERMS[] = {T_MOBILITY, T_KING, T_THREATS, T_SPACE};

// Material: piece values, pairs and the Rodent imbalance terms. Depends only on the piece counts,
// the program side (Keep*) and the parameters, so the result fits into the material hash.
void evalMaterial(const Board& b, EData& e, int prog) {
    const EvalParams& P = evalParams;
    for (int sd = 0; sd < 2; ++sd) {
        const int op = sd ^ 1;
        for (int pt = 0; pt < 5; ++pt) e.add(T_MATERIAL, sd, P.mgMat[pt] * b.cnt[sd][pt], P.egMat[pt] * b.cnt[sd][pt]);
        int tmp = P.npTable[b.cnt[sd][0]] * b.cnt[sd][1] - P.rpTable[b.cnt[sd][0]] * b.cnt[sd][3];
        if (b.cnt[sd][1] > 1) tmp += P[N_PAIR];
        if (b.cnt[sd][3] > 1) tmp += P[R_PAIR];
        if (b.cnt[sd][2] > 1) e.add(T_MATERIAL, sd, P[B_PAIR_MG], P[B_PAIR_EG]);
        if (b.cnt[sd][4]) tmp -= P[ELEPH] * (b.cnt[op][1] + b.cnt[op][2]);
        e.add(T_MATERIAL, sd, tmp, tmp);
    }
    for (int pt = 0; pt < 5; ++pt) e.add(T_MATERIAL, prog, P.keep[pt] * b.cnt[prog][pt], 0);
    {
        const int minorBalance = b.cnt[0][1] + b.cnt[0][2] - b.cnt[1][1] - b.cnt[1][2];
        const int majorBalance = b.cnt[0][3] - b.cnt[1][3] + 2 * b.cnt[0][4] - 2 * b.cnt[1][4];
        if (minorBalance == -1 && majorBalance == 1) e.add(T_MATERIAL, 0, P[A_EXC], P[A_EXC]);
        if (minorBalance == 1 && majorBalance == -1) e.add(T_MATERIAL, 1, P[A_EXC], P[A_EXC]);
    }
    // FR-28 (ME-105): second-order imbalance with the Stockfish 11 tables. Index 0 is the bishop
    // pair; its own bonus is left out because BishopPairMg/Eg already score it. Stockfish units
    // (pawn = 128 mg / 213 eg, result / 16) are converted with SiCE's pawn values.
    if (feature::Imbalance) {
        static constexpr int QO[6][6] = {{0}, {40, 38}, {32, 255, -62}, {0, 104, 4, 0}, {-26, -2, 47, 105, -208},
                                         {-189, 24, 117, 133, -134, -6}};
        static constexpr int QT[6][6] = {{0}, {36, 0}, {9, 63, 0}, {59, 65, 42, 0}, {46, 39, 24, -24, 0},
                                         {97, 100, -42, 137, 268, 0}};
        int cnt[2][6];
        for (int sd = 0; sd < 2; ++sd) {
            cnt[sd][0] = b.cnt[sd][2] > 1;
            for (int pt = 0; pt < 5; ++pt) cnt[sd][pt + 1] = b.cnt[sd][pt];
        }
        int imb[2] = {0, 0};
        for (int sd = 0; sd < 2; ++sd) {
            const int op = sd ^ 1;
            for (int p1 = 2; p1 < 6; ++p1) {  // pieces only: the pawn row clashes with Rodent material
                if (!cnt[sd][p1]) continue;
                int v = 0;
                for (int p2 = 0; p2 <= p1; ++p2) v += QO[p1][p2] * cnt[sd][p2] + QT[p1][p2] * cnt[op][p2];
                imb[sd] += cnt[sd][p1] * v;
            }
        }
        const int d = imb[0] - imb[1];
        e.add(T_MATERIAL, 0, d * P.mgMat[0] / (32 * 128), d * P.egMat[0] / (32 * 213));  // half weight
    }
}

int evaluateFull(const Position& pos, EvalCache* cache, EvalTrace* trace) {
    const EvalParams& P = evalParams;
    Board b;
    loadBoard(pos, b);
    EData e;
    const int prog = cache ? static_cast<int>(cache->programSide) : gProgramSide.load(std::memory_order_relaxed);
    const int sideAtt[2] = {prog == 0 ? P[W_OWN_ATT] : P[W_OPP_ATT], prog == 1 ? P[W_OWN_ATT] : P[W_OPP_ATT]};
    const int sideMob[2] = {prog == 0 ? P[W_OWN_MOB] : P[W_OPP_MOB], prog == 1 ? P[W_OWN_MOB] : P[W_OPP_MOB]};

    e.pawnTakes[0] = pawnAttacksW(b.pcs[0][0]);
    e.pawnTakes[1] = pawnAttacksB(b.pcs[1][0]);
    e.twoPawnsTake[0] = pawnDoubleW(b.pcs[0][0]);
    e.twoPawnsTake[1] = pawnDoubleB(b.pcs[1][0]);
    e.pawnCanTake[0] = fillNorth(e.pawnTakes[0]);
    e.pawnCanTake[1] = fillSouth(e.pawnTakes[1]);
    for (int sd = 0; sd < 2; ++sd) {
        e.allAttacks[sd] = e.pawnTakes[sd] | kingAtt(b.kingSq[sd]);
        e.twiceAttacks[sd] = e.twoPawnsTake[sd] | (e.pawnTakes[sd] & kingAtt(b.kingSq[sd]));
    }

    // Material (material hash). The breakdown per side is only needed as a difference.
    {
        EvalCache::MaterialEntry* me = nullptr;
        const std::uint64_t mk = cache ? materialKey(b, prog) : 0;
        if (cache) me = &cache->materials[mix(mk) & (MATERIAL_HASH_SIZE - 1)];
        if (me && me->key == mk) {
            e.add(T_MATERIAL, 0, me->mg, me->eg);
        } else {
            evalMaterial(b, e, prog);
            if (me) {
                me->key = mk;
                me->mg = e.mg[T_MATERIAL][0] - e.mg[T_MATERIAL][1];
                me->eg = e.eg[T_MATERIAL][0] - e.eg[T_MATERIAL][1];
            }
        }
    }

    // Pawn structure and shelter (pawn hash).
    {
        EvalCache::PawnEntry* pe = nullptr;
        const std::uint64_t pk = cache ? pawnKey(b) : 0;
        if (cache) pe = &cache->pawns[pk & (PAWN_HASH_SIZE - 1)];
        if (pe && pe->key == pk) {
            e.add(T_PAWNS, 0, pe->pawnMg, pe->pawnEg);
            e.add(T_KING, 0, pe->kingMg, pe->kingEg);
        } else {
            EData pd;
            pd.pawnTakes[0] = e.pawnTakes[0];
            pd.pawnTakes[1] = e.pawnTakes[1];
            pd.twoPawnsTake[0] = e.twoPawnsTake[0];
            pd.twoPawnsTake[1] = e.twoPawnsTake[1];
            evalPawnStructure(b, pd);
            for (int sd = 0; sd < 2; ++sd) {
                e.add(T_PAWNS, sd, pd.mg[T_PAWNS][sd], pd.eg[T_PAWNS][sd]);
                e.add(T_KING, sd, pd.mg[T_KING][sd], pd.eg[T_KING][sd]);
            }
            if (pe) {
                pe->key = pk;
                pe->pawnMg = static_cast<std::int16_t>(pd.mg[T_PAWNS][0] - pd.mg[T_PAWNS][1]);
                pe->pawnEg = static_cast<std::int16_t>(pd.eg[T_PAWNS][0] - pd.eg[T_PAWNS][1]);
                pe->kingMg = static_cast<std::int16_t>(pd.mg[T_KING][0] - pd.mg[T_KING][1]);
                pe->kingEg = static_cast<std::int16_t>(pd.eg[T_KING][0] - pd.eg[T_KING][1]);
            }
        }
    }

    const int rawPhase = b.cnt[0][1] + b.cnt[1][1] + b.cnt[0][2] + b.cnt[1][2] + 2 * (b.cnt[0][3] + b.cnt[1][3]) +
                         4 * (b.cnt[0][4] + b.cnt[1][4]);
    const int phase = std::min(24, rawPhase);
    // Piece-square tables: primary and secondary style, weights shifted towards the table that
    // currently likes the position more (Rodent's "piece/square table magic interpolation").
    int pstMg = 0, pstEg = 0;
    {
        int mgS[2][2] = {}, egS[2][2] = {};  // [primary/secondary][side]
        const Position::PstSums& inc = pos.pstSums();
        if (Position::IncrementalPst && inc.version == evalParamsVersion.load(std::memory_order_relaxed)) {
            // FR-149: sums kept up to date by Position::makeMove.
            for (int k = 0; k < 2; ++k)
                for (int sd = 0; sd < 2; ++sd) mgS[k][sd] = inc.mg[k][sd], egS[k][sd] = inc.eg[k][sd];
        } else {
            for (int sd = 0; sd < 2; ++sd)
                for (int pt = 0; pt < 6; ++pt) {
                    U64 pcs = b.pcs[sd][pt];
                    while (pcs) {
                        const int sq = popFirst(pcs);
                        for (int k = 0; k < 2; ++k) {
                            mgS[k][sd] += P.mgPst[k][sd][pt][sq];
                            egS[k][sd] += P.egPst[k][sd][pt][sq];
                        }
                    }
                }
        }
        const int primMg = mgS[0][0] - mgS[0][1], primEg = egS[0][0] - egS[0][1];
        const int secMg = mgS[1][0] - mgS[1][1], secEg = egS[1][0] - egS[1][1];
        const int prim = taper(primMg, primEg, phase), sec = taper(secMg, secEg, phase);
        // Rodent decides the shift from White's point of view, which favours White and breaks
        // colour symmetry (EVL-04). SiCE decides it from the side to move's point of view.
        const int delta = (b.stm == 0 ? 1 : -1) * (50 * (prim - sec)) / 100;
        const int shift = std::min(static_cast<int>(std::sqrt(static_cast<double>(std::abs(delta)))), 40);
        int wPrim = P[W_PRIM], wSec = P[W_SECO];
        if (delta > 0) wPrim += shift, wSec -= shift;
        if (delta < 0) wPrim -= shift, wSec += shift;
        pstMg = percent(primMg, wPrim) + percent(secMg, wSec);
        pstEg = percent(primEg, wPrim) + percent(secEg, wSec);
    }

    // Lazy evaluation (ME-126, Stockfish 11 LazyThreshold): if material, pawn structure and
    // piece-square tables alone are far from equal, the expensive terms (mobility, king attack,
    // threats, patterns) cannot change the outcome; return the partial score with draw scaling.
    // The threshold grows with the attack and mobility weights of a profile and with Dynamism.
    if (feature::LazyEval && !trace && gKnowledge.load(std::memory_order_relaxed) == 100) {
        int mg = pstMg, eg = pstEg;
        for (int t : {T_MATERIAL, T_PAWNS}) {
            mg += e.mg[t][0] - e.mg[t][1];
            eg += e.eg[t][0] - e.eg[t][1];
        }
        mg += percent(e.mg[T_KING][0] - e.mg[T_KING][1], P.dynamism);
        eg += percent(e.eg[T_KING][0] - e.eg[T_KING][1], P.dynamism);
        int v = taper(mg, eg, phase);
        const int npm = 300 * (b.cnt[0][1] + b.cnt[1][1] + b.cnt[0][2] + b.cnt[1][2]) +
                        500 * (b.cnt[0][3] + b.cnt[1][3]) + 900 * (b.cnt[0][4] + b.cnt[1][4]);
        const int weight = std::max(
            100, percent(std::max({100, sideAtt[0], sideAtt[1], sideMob[0], sideMob[1]}), P.dynamism));
        const int threshold = (feature::LazyMargin + npm / 30) * weight / 100;
        if (std::abs(v) > threshold) {
            const int scale = !feature::DrawScaling ? 64 : drawFactor(b, v > 0 ? 0 : 1, rawPhase);
            return std::clamp(v * scale / 64, -10000, 10000);
        }
    }

    // Pieces (mobility, king attack units, tropism).
    evalPieces(pos, b, e, 0, sideMob);
    evalPieces(pos, b, e, 1, sideMob);

    evalPassers(b, e, 0);
    evalPassers(b, e, 1);
    evalUnstoppable(b, e);
    if (feature::RookEndgames && isRookEndgame(b)) {
        evalRookEndgame(b, e, 0);
        evalRookEndgame(b, e, 1);
    }
    if (feature::Threats) {
        evalThreats(b, e, 0);
        evalThreats(b, e, 1);
    }
    if (feature::MoreThreats) {
        evalMoreThreats(b, e, 0);
        evalMoreThreats(b, e, 1);
        evalPinsAndThreats(b, e, 0);
        evalPinsAndThreats(b, e, 1);
    }
    if (feature::PieceTerms) evalPatterns(b, e);
    if (ClosednessTerm) evalClosedness(b, e);
    e.add(T_TEMPO, b.stm, P.tempoMg, P.tempoEg);
    evalKingAttack(b, e, 0, sideAtt);
    evalKingAttack(b, e, 1, sideAtt);

    if (feature::DrawScaling) {
        const int mh = matingHelp(b, rawPhase);
        e.add(T_MATING, 0, mh, mh);
    }

    int total = 0;
    int mgT[T_NUM], egT[T_NUM], bl[T_NUM];
    for (int t = 0; t < T_NUM; ++t) {
        mgT[t] = e.mg[t][0] - e.mg[t][1];
        egT[t] = e.eg[t][0] - e.eg[t][1];
    }
    mgT[T_PST] = pstMg;
    egT[T_PST] = pstEg;
    if (P.dynamism != 100)
        for (int t : DYNAMIC_TERMS) {
            mgT[t] = percent(mgT[t], P.dynamism);
            egT[t] = percent(egT[t], P.dynamism);
        }
    if (feature::Complexity) {
        int egSum = 0;
        for (int t = 0; t < T_NUM; ++t) egSum += egT[t];
        egT[T_COMPLEXITY] = complexity(b, egSum);
    }
    const int knowledge = gKnowledge.load(std::memory_order_relaxed);
    for (int t = 0; t < T_NUM; ++t) bl[t] = taper(mgT[t], egT[t], phase);
    if (knowledge < 100)  // FR-121
        for (int t = 0; t < T_NUM; ++t)
            if (t != T_MATERIAL && t != T_PST) bl[t] = bl[t] * knowledge / 100;
    for (int t = 0; t < T_NUM; ++t) total += bl[t];
    // Draw scaling of the stronger side (EXT-36).
    int scale = !feature::DrawScaling ? 64
                : total > 0           ? drawFactor(b, 0, rawPhase)
                : total < 0           ? drawFactor(b, 1, rawPhase)
                                      : 64;
    if (feature::EndgameScaling && scale == 64 && total != 0) scale = endgameScale(b, total > 0 ? 0 : 1, phase);
    total = total * scale / 64;
    total = std::clamp(total, -10000, 10000);

    if (trace) {
        for (int t = 0; t < T_NUM; ++t) {
            trace->mg[t] = mgT[t];
            trace->eg[t] = egT[t];
            trace->blended[t] = bl[t];
        }
        trace->phase = phase;
        trace->scale = scale;
        trace->total = total;
    }
    return total;
}

}  // namespace

EvalCache::EvalCache() : pawns(PAWN_HASH_SIZE), evals(EVAL_HASH_SIZE), materials(MATERIAL_HASH_SIZE) {}

void EvalCache::clear() {
    std::fill(pawns.begin(), pawns.end(), PawnEntry{});
    std::fill(evals.begin(), evals.end(), EvalEntry{});
    std::fill(materials.begin(), materials.end(), MaterialEntry{});
}

void EvalCache::checkVersion() {
    const std::uint32_t v = evalParamsVersion.load(std::memory_order_relaxed);
    if (v != version) {
        clear();
        version = v;
    }
}

void setEvalKnowledge(int percent) {
    percent = std::clamp(percent, 0, 100);
    if (gKnowledge.exchange(percent, std::memory_order_relaxed) != percent) evalParamsChanged();
}

void setProgramSide(Color c) { gProgramSide.store(c == Color::WHITE ? 0 : 1, std::memory_order_relaxed); }
Color programSide() { return gProgramSide.load(std::memory_order_relaxed) == 0 ? Color::WHITE : Color::BLACK; }

int evaluate(const Position& pos, EvalCache* cache) {
    int score;
    if (cache) {
        // The asymmetric weights depend on the program side, so it is part of the key.
        const std::uint64_t key = pos.key() ^ (cache->programSide == Color::BLACK ? 0xA5A5A5A5DEADBEEFULL : 0);
        EvalCache::EvalEntry& ee = cache->evals[key & (EVAL_HASH_SIZE - 1)];
        if (ee.key == key) {
            score = ee.score;
        } else {
            score = evaluateFull(pos, cache, nullptr);
            ee.key = key;
            ee.score = score;
        }
    } else {
        score = evaluateFull(pos, nullptr, nullptr);
    }
    return pos.sideToMove() == Color::WHITE ? score : -score;
}

int evaluate(const Position& pos, EvalTrace& trace) {
    const int score = evaluateFull(pos, nullptr, &trace);
    return pos.sideToMove() == Color::WHITE ? score : -score;
}

}  // namespace sice
