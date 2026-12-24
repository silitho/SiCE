// SiCE – layer 3: own move ordering on top of chess-library's legal move generation.
// Order (SPEC SRC-03): TT move, good captures (MVV-LVA, SEE >= 0) and queen promotions,
// killer moves, counter move (FR-09), quiet moves by history and continuation history
// (FR-01, FR-09), bad captures (SEE < 0). Captures of equal value by capture history (FR-13).
// Staged (FR-94).
#pragma once

#include <array>
#include <cstdint>
#include <cstring>
#include <string>

#include "position.h"

namespace sice {

constexpr int MAX_PLY = 128;

// History heuristic table [color][from][to], kept in [-HistoryMax, HistoryMax].
struct HistoryTable {
    static constexpr int HistoryMax = 16384;
    std::int16_t table[2][64][64];

    void clear() { std::memset(table, 0, sizeof(table)); }
    int get(Color c, Move m) const { return table[static_cast<int>(c)][m.from().index()][m.to().index()]; }
    // Gravity update: bonus > 0 rewards, bonus < 0 penalizes.
    void update(Color c, Move m, int bonus) {
        std::int16_t& e = table[static_cast<int>(c)][m.from().index()][m.to().index()];
        int clamped = bonus < -HistoryMax ? -HistoryMax : (bonus > HistoryMax ? HistoryMax : bonus);
        e = static_cast<std::int16_t>(e + clamped - e * (clamped < 0 ? -clamped : clamped) / HistoryMax);
    }
};

// Gravity update shared by all history tables: bonus > 0 rewards, bonus < 0 penalizes, the
// entry stays within [-HistoryTable::HistoryMax, HistoryTable::HistoryMax].
inline void gravityUpdate(std::int16_t& e, int bonus) {
    constexpr int M = 16384;
    const int b = bonus < -M ? -M : (bonus > M ? M : bonus);
    e = static_cast<std::int16_t>(e + b - e * (b < 0 ? -b : b) / M);
}

// FR-158: history of the first plies below the root, cleared at the start of every search [ply][from][to].
struct LowPlyHistoryTable {
    static constexpr int PLIES = 5;
    std::int16_t table[PLIES][64][64];
    void clear() { std::memset(table, 0, sizeof(table)); }
    int get(int ply, Move m) const { return table[ply][m.from().index()][m.to().index()]; }
    void update(int ply, Move m, int bonus) {
        if (ply < PLIES) gravityUpdate(table[ply][m.from().index()][m.to().index()], bonus);
    }
};

// FR-09: continuation history. For the move made one ply (counter history) or two plies
// (follow-up history) earlier, identified by its piece and target square, a table
// [piece][to] scores the quiet replies. Index 12 of the outer piece stands for "no move"
// (root, null move); its rows are never updated and stay 0.
struct ContinuationHistory {
    using Row = std::int16_t[12][64];
    std::int16_t table[13][64][12][64];
    void clear() { std::memset(table, 0, sizeof(table)); }
    Row* row(int piece, int to) { return &table[piece][to]; }
};

// FR-09: counter move, the quiet move that last refuted a move (by piece and target square).
struct CounterMoveTable {
    Move moves[12][64];
    void clear() {
        for (auto& r : moves)
            for (auto& m : r) m = Move(Move::NO_MOVE);
    }
};

// FR-13: capture history [moving piece][to][captured piece type: P N B R Q, 5 = none].
struct CaptureHistory {
    std::int16_t table[12][64][6];
    void clear() { std::memset(table, 0, sizeof(table)); }
    static int capturedIndex(PieceType pt) {
        const int i = static_cast<int>(pt);
        return i >= 0 && i < 5 ? i : 5;
    }
    std::int16_t& at(const Position& pos, Move m) {
        return table[static_cast<int>(pos.pieceOn(m.from()).internal())][m.to().index()]
                    [capturedIndex(pos.capturedPiece(m))];
    }
    int get(const Position& pos, Move m) const {
        return const_cast<CaptureHistory*>(this)->at(pos, m);
    }
};

struct KillerTable {
    Move moves[MAX_PLY + 4][2];
    void clear() {
        for (auto& k : moves) k[0] = k[1] = Move(Move::NO_MOVE);
    }
    void update(int ply, Move m) {
        if (moves[ply][0] != m) {
            moves[ply][1] = moves[ply][0];
            moves[ply][0] = m;
        }
    }
};

// What the main-search move picker reads besides the position (all may be null).
struct OrderingTables {
    const KillerTable* killers = nullptr;
    const HistoryTable* history = nullptr;
    const ContinuationHistory::Row* cont1 = nullptr;  // previous move (counter history)
    const ContinuationHistory::Row* cont2 = nullptr;  // move before that (follow-up history)
    const ContinuationHistory::Row* cont4 = nullptr;  // own move four plies back (ME-182)
    const LowPlyHistoryTable* lowPly = nullptr;       // only in the first plies (FR-158)
    Move counterMove{Move::NO_MOVE};
    const CaptureHistory* captures = nullptr;
};

// MVV-LVA score of a capture or promotion (higher = better).
int mvvLva(const Position& pos, Move m);

// Staged move picker (FR-94): the TT move is tried before any move generation, captures are
// generated before quiet moves, and quiet moves only when they are needed. Move generation
// itself stays in chess-library (legal moves only); only the order of the calls changes.
class MovePicker {
   public:
    // Main search: TT move, good captures (incl. queen promotions), killers, quiet moves by
    // history, bad captures, under-promotions.
    MovePicker(const Position& pos, Move ttMove, int ply, const OrderingTables& tables);
    // Quiescence: TT move, good captures and queen promotions, quiet checks (if withChecks),
    // bad captures. In check: all evasions.
    MovePicker(const Position& pos, Move ttMove, bool withChecks);

    // Returns the next move or Move::NO_MOVE when exhausted.
#ifdef SICE_CHECK_MOVEPICKER
    Move next() {
        const Move m = pick();
        check(m);
        return m;
    }
#else
    Move next() { return pick(); }
#endif
    // True if the last move returned by next() was ordered as a bad capture (SEE < 0).
    bool lastWasBadCapture() const { return lastBad_; }

   private:
    enum class Stage {
        TT, GenCaptures, GoodCaptures, Killer1, Killer2, Counter, GenQuiets, Quiets, BadCaptures, Late,
        QTT, QGenCaptures, QGoodCaptures, QGenChecks, QChecks, QBadCaptures,
        Evasions, EvasionPick, Done
    };
    struct ScoredList {
        Movelist moves;
        std::array<int, 256> scores;  // written before read; not zeroed (ME-120: 4 KB per picker)
        int index = 0;
        void add(Move m, int s) {
            scores[moves.size()] = s;
            moves.add(m);
        }
        Move pickBest();  // selection of the highest score, NO_MOVE when empty
    };

    Move pick();
    void generateCaptures();
    bool isQueenPromotion(Move m) const { return pos_.isPromotion(m) && m.promotionType() == PieceType::QUEEN; }
    bool tactical(Move m) const { return pos_.isCapture(m) || isQueenPromotion(m); }

    const Position& pos_;
    Move ttMove_;
    OrderingTables t_;
    int quietScore(Move m) const;
    int captureScore(Move m) const;
    int ply_ = 0;
    bool withChecks_ = false;
    Stage stage_;
    Move killer1_{Move::NO_MOVE};
    Move killer2_{Move::NO_MOVE};  // second killer, if it was returned
    Move counter_{Move::NO_MOVE};  // counter move, if it was returned
    ScoredList good_, bad_, quiets_, late_;
    bool lastBad_ = false;

#ifdef SICE_CHECK_MOVEPICKER
    // Self-check (ME-313, SPEC EXT-05): compares the delivered moves with the legal moves.
    void check(Move m);
    [[noreturn]] void checkFailed(const char* what, Move m) const;
    bool quiescence_ = false;
    bool checkStarted_ = false;
    bool checkDone_ = false;
    Movelist legal_;      // all legal moves of the position
    Movelist delivered_;  // moves returned so far
#endif
};

#ifdef SICE_CHECK_MOVEPICKER
// Totals of the self-check since the program start, as one line for `bench`.
std::string movePickerCheckSummary();
#endif

}  // namespace sice
