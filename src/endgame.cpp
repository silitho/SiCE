// SiCE – tools: random start positions for endgame training (see endgame.h).
#include "endgame.h"

#include <cctype>
#include <random>

#include "bitbase.h"
#include "syzygy.h"

namespace sice::endgame {

namespace {

// Enough to find the rare quiet wins in materials that are mostly drawn, such as KRKR.
constexpr int MAX_TRIES = 50000;

// Splits "KBNK" into "KBN" and "k"; false if it is not a valid material for White to win.
bool parseMaterial(const std::string& text, std::string& white, std::string& black) {
    if (text.size() < 3 || text.size() > static_cast<std::size_t>(MAX_PIECES) || text[0] != 'K') return false;
    if (text.find_first_not_of("KQRBNP") != std::string::npos) return false;
    const std::size_t second = text.find('K', 1);
    if (second == std::string::npos || second == 1 || text.find('K', second + 1) != std::string::npos) return false;
    white = text.substr(0, second);
    black.clear();
    for (char c : text.substr(second)) black += static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return true;
}

// Puts the pieces on random squares; false if a pawn stands on the first or last rank.
bool randomFen(const std::string& pieces, std::mt19937_64& rng, std::string& fen) {
    char board[64] = {};
    for (char c : pieces) {
        int sq;
        do sq = static_cast<int>(rng() % 64);
        while (board[sq]);
        if ((c == 'P' || c == 'p') && (sq < 8 || sq >= 56)) return false;
        board[sq] = c;
    }
    fen.clear();
    for (int r = 7; r >= 0; --r) {
        int empty = 0;
        for (int f = 0; f < 8; ++f) {
            const char c = board[r * 8 + f];
            if (!c) {
                ++empty;
                continue;
            }
            if (empty) fen += std::to_string(empty);
            empty = 0;
            fen += c;
        }
        if (empty) fen += std::to_string(empty);
        if (r) fen += '/';
    }
    fen += " w - - 0 1";
    return true;
}

// Two bishops of one side on squares of the same colour (only possible after a promotion).
bool sameColouredBishops(const Position& pos) {
    for (Color c : {Color::WHITE, Color::BLACK}) {
        const std::uint64_t b = pos.pieces(PieceType::BISHOP, c).getBits();
        constexpr std::uint64_t dark = 0xAA55AA55AA55AA55ULL;
        if (pos.pieces(PieceType::BISHOP, c).count() == 2 && ((b & dark) == 0 || (b & ~dark) == 0)) return true;
    }
    return false;
}

// Neither side in check, and White has moves but no capture, promotion or mate at once.
bool quietStart(Position& pos) {
    if (pos.inCheck() || pos.isInsufficientMaterial() || sameColouredBishops(pos)) return false;
    Movelist moves;
    pos.legalMoves(moves);
    for (const Move m : moves) {
        if (pos.isTactical(m)) return false;
        pos.makeMove(m);
        const bool mate = pos.inCheck() && !pos.hasLegalMove();
        pos.unmakeMove(m);
        if (mate) return false;
    }
    return !moves.empty();
}

// Result for the side to move, or tb::PROBE_FAILED.
int probe(const Position& pos, const SearchSettings& set) {
    int wdl = tb::PROBE_FAILED;
    if (set.useSyzygy && tb::probeable(pos, set.tbProbeLimit)) wdl = tb::probeWdl(pos);
    if (wdl != tb::PROBE_FAILED) return set.tbRule50 ? wdl : wdl > 0 ? 2 : wdl < 0 ? -2 : 0;
    if (!set.useBitbases || pos.pieceCount() > bitbase::MAX_PIECES) return tb::PROBE_FAILED;
    // Tables with 4 pieces and pawns can take more than a minute: they are computed in the
    // background and used as soon as they are ready.
    if (pos.pieceCount() == bitbase::MAX_PIECES && !pos.pieces(PieceType::PAWN).empty()) bitbase::prepare(pos);
    else bitbase::prepareAndWait(pos);
    const int b = bitbase::probe(pos);
    return b == bitbase::PROBE_FAILED ? tb::PROBE_FAILED : b;
}

}  // namespace

Start randomStart(const std::string& material, const SearchSettings& set, std::uint64_t seed) {
    Start start;
    for (char c : material) start.material += static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    std::string white, black;
    if (!parseMaterial(start.material, white, black)) return start;
    start.status = Status::NoPosition;
    std::mt19937_64 rng(seed);
    Position pos;
    std::string fen;
    for (int i = 0; i < MAX_TRIES; ++i) {
        if (!randomFen(white + black, rng, fen) || !pos.setFen(fen) || !quietStart(pos)) continue;
        const int wdl = probe(pos, set);
        if (wdl != tb::PROBE_FAILED && wdl != 2) continue;
        start.status = wdl == 2 ? Status::Won : Status::Unknown;
        start.fen = fen;
        return start;
    }
    return start;
}

}  // namespace sice::endgame
