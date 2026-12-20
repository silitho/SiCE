// SiCE – Syzygy tablebases via Fathom (external/fathom, unmodified).
#include "syzygy.h"

#include <algorithm>
#include <mutex>

#include "tbprobe.h"

int sice_tb_num_wdl();  // defined in fathom.cpp

namespace sice::tb {

namespace {

std::mutex initMutex;
int gLargest = 0;
int gCount = 0;

struct Bits {
    std::uint64_t white, black, kings, queens, rooks, bishops, knights, pawns;
    unsigned rule50, ep;
    bool turn;
};

Bits bits(const Position& pos) {
    auto bb = [&](PieceType::underlying pt) { return pos.pieces(PieceType(pt)).getBits(); };
    Bits b;
    b.white = pos.us(Color::WHITE).getBits();
    b.black = pos.us(Color::BLACK).getBits();
    b.kings = bb(PieceType::KING);
    b.queens = bb(PieceType::QUEEN);
    b.rooks = bb(PieceType::ROOK);
    b.bishops = bb(PieceType::BISHOP);
    b.knights = bb(PieceType::KNIGHT);
    b.pawns = bb(PieceType::PAWN);
    b.rule50 = static_cast<unsigned>(pos.halfmoveClock());
    const Square ep = pos.board().enpassantSq();
    b.ep = ep == Square::NO_SQ ? 0u : static_cast<unsigned>(ep.index());
    b.turn = pos.sideToMove() == Color::WHITE;
    return b;
}

Move toMove(const Position& pos, TbMove tm) {
    const int from = TB_MOVE_FROM(tm), to = TB_MOVE_TO(tm), promo = TB_MOVE_PROMOTES(tm);
    Movelist moves;
    pos.legalMoves(moves);
    for (const Move m : moves) {
        if (m.from().index() != from || m.to().index() != to) continue;
        const bool isPromo = m.typeOf() == Move::PROMOTION;
        if (isPromo != (promo != TB_PROMOTES_NONE)) continue;
        if (isPromo) {
            static const PieceType::underlying pt[5] = {PieceType::NONE, PieceType::QUEEN, PieceType::ROOK,
                                                        PieceType::BISHOP, PieceType::KNIGHT};
            if (m.promotionType() != PieceType(pt[promo])) continue;
        }
        return m;
    }
    return Move(Move::NO_MOVE);
}

}  // namespace

bool init(const std::string& path) {
    std::lock_guard<std::mutex> lock(initMutex);
    tb_free();
    gLargest = gCount = 0;
    if (path.empty()) return true;
    if (!tb_init(path.c_str())) return false;
    gLargest = static_cast<int>(TB_LARGEST);
    gCount = sice_tb_num_wdl();
    return gLargest > 0;
}

int tableCount() { return gCount; }
int largest() { return gLargest; }

bool probeable(const Position& pos, int maxPieces) {
    return gLargest > 0 && pos.pieceCount() <= std::min(gLargest, maxPieces) && pos.board().castlingRights().isEmpty();
}

int probeWdl(const Position& pos) {
    if (!probeable(pos) || pos.halfmoveClock() != 0) return PROBE_FAILED;
    const Bits b = bits(pos);
    const unsigned r = tb_probe_wdl(b.white, b.black, b.kings, b.queens, b.rooks, b.bishops, b.knights, b.pawns,
                                    0, 0, b.ep, b.turn);
    if (r == TB_RESULT_FAILED) return PROBE_FAILED;
    return static_cast<int>(r) - 2;  // TB_LOSS 0 .. TB_WIN 4
}

bool probeRoot(const Position& pos, std::vector<Move>& keep, int& wdl, bool rule50, int maxPieces) {
    keep.clear();
    if (!probeable(pos, maxPieces)) return false;
    const Bits b = bits(pos);
    static TbRootMoves results;  // large; the root probe runs once per search (not thread safe)
    static std::mutex rootMutex;
    std::lock_guard<std::mutex> lock(rootMutex);
    results.size = 0;
    int ok = tb_probe_root_dtz(b.white, b.black, b.kings, b.queens, b.rooks, b.bishops, b.knights, b.pawns,
                               b.rule50, 0, b.ep, b.turn, false, rule50, &results);
    if (!ok) {
        results.size = 0;
        ok = tb_probe_root_wdl(b.white, b.black, b.kings, b.queens, b.rooks, b.bishops, b.knights, b.pawns,
                               b.rule50, 0, b.ep, b.turn, rule50, &results);
    }
    if (!ok || results.size == 0) return false;
    int best = results.moves[0].tbRank;
    for (unsigned i = 1; i < results.size; ++i) best = std::max(best, static_cast<int>(results.moves[i].tbRank));
    for (unsigned i = 0; i < results.size; ++i) {
        if (results.moves[i].tbRank != best) continue;
        const Move m = toMove(pos, results.moves[i].move);
        if (m != Move::NO_MOVE) keep.push_back(m);
    }
    // Rank border between win and draw is 900 with the 50-move rule (Fathom).
    wdl = best >= 900 ? 2 : best > 0 ? 1 : best == 0 ? 0 : best > -900 ? -1 : -2;
    if (!rule50) wdl = wdl > 0 ? 2 : wdl < 0 ? -2 : 0;
    return !keep.empty();
}

}  // namespace sice::tb
