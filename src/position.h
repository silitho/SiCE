// SiCE – layers 2 and 3: thin wrapper around chess-library (board, legal move generation).
// The board itself is not reimplemented: all state, make/unmake, Zobrist hashing and legal
// move generation come from chess-library. This header only adds the interface SiCE needs.
#pragma once

#include <cstdint>
#include <string>
#include <vector>

#include "chess-library/chess.hpp"
#include "params.h"

namespace sice {

using chess::Bitboard;
using chess::Color;
using chess::Move;
using chess::Movelist;
using chess::Piece;
using chess::PieceType;
using chess::Square;

using Key = std::uint64_t;

// FEN limits (ME-80). The longest legal FEN has about 90 characters; longer input is rejected.
constexpr std::size_t MAX_FEN_LENGTH = 128;
constexpr int MAX_HALFMOVE_CLOCK = 150;

// Piece values used for move ordering (MVV-LVA) and SEE, indexed by PieceType
// (PAWN, KNIGHT, BISHOP, ROOK, QUEEN, KING, NONE).
inline constexpr int SeeValue[7] = {100, 325, 325, 500, 975, 20000, 0};

class Position {
   public:
    Position();

    // Sets a position from FEN. In Chess960 mode X-FEN (KQkq) and Shredder-FEN (file letters)
    // are accepted. Returns false (and leaves the position unchanged) on an invalid FEN.
    bool setFen(const std::string& fen, bool chess960 = false);
    void setStartpos(bool chess960 = false);
    std::string fen() const;

    bool chess960() const { return board_.chess960(); }

    // Zobrist key of chess-library. It uses the Polyglot random table and is
    // Polyglot-compatible (SPEC appendix D), so it is also the opening book key.
    Key key() const { return board_.hash(); }
    Key polyglotKey() const { return board_.hash(); }

    Color sideToMove() const { return board_.sideToMove(); }
    bool inCheck() const { return board_.inCheck(); }
    int halfmoveClock() const { return static_cast<int>(board_.halfMoveClock()); }
    int fullmoveNumber() const { return static_cast<int>(board_.fullMoveNumber()); }
    int gamePly() const { return static_cast<int>(history_.size()); }

    Piece pieceOn(Square sq) const { return board_.at(sq); }
    PieceType pieceTypeOn(Square sq) const { return board_.at<PieceType>(sq); }
    Bitboard pieces(PieceType pt, Color c) const { return board_.pieces(pt, c); }
    Bitboard pieces(PieceType pt) const { return board_.pieces(pt); }
    Bitboard occupied() const { return board_.occ(); }
    Bitboard us(Color c) const { return board_.us(c); }
    Square kingSq(Color c) const { return board_.kingSq(c); }
    bool hasNonPawnMaterial(Color c) const { return board_.hasNonPawnMaterial(c); }
    int pieceCount() const { return board_.occ().count(); }

    // Legal moves only (chess-library). No pseudo-legal generation in SiCE.
    void legalMoves(Movelist& moves) const { chess::movegen::legalmoves(moves, board_); }
    void legalCaptures(Movelist& moves) const {
        chess::movegen::legalmoves<chess::movegen::MoveGenType::CAPTURE>(moves, board_);
    }
    void legalQuiets(Movelist& moves) const {
        chess::movegen::legalmoves<chess::movegen::MoveGenType::QUIET>(moves, board_);
    }
    bool hasLegalMove() const { return chess::movegen::anylegalmoves(board_); }
    // True if a move (e.g. from the TT) is legal in this position.
    bool isLegal(Move m) const;

    bool isCapture(Move m) const { return board_.isCapture(m); }
    bool isPromotion(Move m) const { return m.typeOf() == Move::PROMOTION; }
    bool isTactical(Move m) const { return isCapture(m) || isPromotion(m); }
    // Same result as chess-library's Board::givesCheck. Normal moves use the check squares and
    // discovered-check candidates of the position, computed once per position and kept per ply,
    // so that all moves of a node share them; other move types go to chess-library.
    bool givesCheck(Move m) const;
    // The legal quiet moves that give check, in the order of legalQuiets (quiescence check stage).
    // Shares one lookup of the check information for all moves.
    void legalQuietChecks(Movelist& moves) const;
    PieceType movedPiece(Move m) const { return board_.at<PieceType>(m.from()); }
    PieceType capturedPiece(Move m) const;

    // Static exchange evaluation: true if the exchange on the target square of m
    // gains at least `threshold` centipawns (SeeValue scale).
    bool seeGe(Move m, int threshold) const;

    void makeMove(Move m) {
        history_.push_back(m);
        keys_.push_back(board_.hash());
        pfnStack_.push_back(pliesFromNull_++);
        pstStack_.push_back(pst_);
        if (IncrementalPst) pstMove(m);
        board_.makeMove(m);
        if (IncrementalPst && pst_.version == 0) pstRefresh();
    }
    void unmakeMove(Move m) {
        board_.unmakeMove(m);
        history_.pop_back();
        keys_.pop_back();
        pliesFromNull_ = pfnStack_.back();
        pfnStack_.pop_back();
        pst_ = pstStack_.back();
        pstStack_.pop_back();
    }
    void makeNullMove() {
        keys_.push_back(board_.hash());
        pfnStack_.push_back(pliesFromNull_);
        pliesFromNull_ = 0;
        board_.makeNullMove();
    }
    void unmakeNullMove() {
        board_.unmakeNullMove();
        keys_.pop_back();
        pliesFromNull_ = pfnStack_.back();
        pfnStack_.pop_back();
    }

    // True if the position occurred at least `count` times before (2 = threefold repetition).
    bool isRepetition(int count = 1) const { return board_.isRepetition(count); }
    // Draw detection of the search, `ply` plies below its root (SPEC DRW-01): one earlier
    // occurrence in the line, including the root, is enough. Positions of the game before the
    // root count only at the third occurrence, because the opponent can still deviate.
    bool isSearchRepetition(int ply) const {
        return board_.isRepetition(1) && (repeatsWithin(ply) || board_.isRepetition(2));
    }
    bool isFiftyMoveDraw() const { return board_.isHalfMoveDraw(); }
    // Dead positions (SPEC DRW-03), from chess-library: K vs K, K+B or K+N vs K, K+B vs K+B with
    // same-coloured bishops, K+B+B vs K with same-coloured bishops. K+N+N vs K can still be mated.
    bool isInsufficientMaterial() const { return board_.isInsufficientMaterial(); }
    // Upcoming repetition (FR-16, SPEC EXT-37): true if the side to move has a legal-looking
    // reversible move that leads back to a position already on the search path (within the
    // last `ply` plies). Uses the cuckoo tables of Marcel van Kervinck's method.
    bool hasUpcomingRepetition(int ply) const;

    // Moves played since the last setFen (game history for "undo").
    const std::vector<Move>& history() const { return history_; }
    // m captures on the square where the opponent has just captured.
    bool isRecapture(Move m) const;
    // Keys of the positions before each of these moves, oldest first.
    const std::vector<Key>& earlierKeys() const { return keys_; }

    // Notation. UCI: Chess960 castling as "king takes own rook", otherwise e1g1.
    std::string toUci(Move m) const { return chess::uci::moveToUci(m, chess960()); }
    // Move as SiCE sends it to the GUI (bestmove, ponder, pv, currmove): like toUci, but castling
    // in standard chess follows the option CastleNotation (FR-56, SPEC EXT-42).
    std::string toUciOut(Move m) const;
    std::string toSan(Move m) const { return chess::uci::moveToSan(board_, m); }
    // Parses a UCI move; returns Move::NO_MOVE if it is not a legal move here.
    Move parseUci(const std::string& s) const;
    // Parses a SAN move (Nf3, exd5, O-O, e8=Q); returns Move::NO_MOVE if illegal or invalid.
    Move parseSan(const std::string& s) const;
    // Accepts UCI or SAN.
    Move parseMove(const std::string& s) const;

    const chess::Board& board() const { return board_; }

    // FR-149: piece-square sums of both PST styles, kept up to date by makeMove so that the
    // evaluation need not loop over all pieces. [primary/secondary][side]. Valid only while
    // version equals evalParamsVersion; otherwise the evaluation sums the tables itself.
    static constexpr bool IncrementalPst = true;
    struct PstSums {
        int mg[2][2] = {};
        int eg[2][2] = {};
        std::uint32_t version = 0;  // evalParamsVersion the sums belong to, 0 = invalid
    };
    const PstSums& pstSums() const { return pst_; }

    // True if the castling field of a FEN can only be read as Chess960 (Shredder-FEN letters).
    static bool fenLooksLike960(const std::string& fen);
    // Back rank of Chess960 start position n (0-959, Scharnagl numbering; 518 is RNBQKBNR).
    static std::string chess960BackRank(int n);
    // FEN of that start position, castling rights as rook files (Shredder-FEN).
    static std::string chess960StartFen(int n);

   private:
    chess::Board board_;
    std::vector<Move> history_;
    // Keys of the earlier positions (one per move or null move made since setFen) and the
    // number of plies since the last null move; used by hasUpcomingRepetition().
    std::vector<Key> keys_;
    std::vector<int> pfnStack_;
    int pliesFromNull_ = 0;
    bool repeatsWithin(int plies) const;  // the same key occurred at most `plies` plies ago
    PstSums pst_;
    std::vector<PstSums> pstStack_;
    void pstMove(Move m);  // applies the PST change of m (before it is made on the board)
    void pstRefresh();     // sums all pieces with the current parameters

    // Check information of the position with the given key (see givesCheck), one slot per
    // number of moves made, so that returning from a child finds the parent's entry again.
    struct CheckInfo {
        Key key = 0;
        bool valid = false;
        Square ksq;                  // king of the side not to move
        std::uint64_t checkSq[7];    // squares from which a piece type checks that king; [6] = NONE
        std::uint64_t discoverers;   // own pieces whose move may uncover a check
    };
    mutable std::vector<CheckInfo> checkInfo_;
    const CheckInfo& checkInfo() const;
};

// CastleNotation (Rodent): how castling is sent to the GUI in standard chess.
enum class CastleNotation { KingMove, OO, TakeRook };
void setCastleNotation(CastleNotation n);

// Perft: number of leaf nodes at the given depth (legal moves only, bulk counting).
std::uint64_t perft(Position& pos, int depth);

}  // namespace sice
