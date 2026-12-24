// SiCE – layer 3: staged move ordering (SPEC SRC-03, FR-94).
#include "movepick.h"

#include <algorithm>

#ifdef SICE_CHECK_MOVEPICKER
#include <atomic>
#include <cstdlib>

#include "output.h"
#endif

namespace sice {

int mvvLva(const Position& pos, Move m) {
    int victim = SeeValue[static_cast<int>(pos.capturedPiece(m))];
    if (victim >= SeeValue[5]) victim = 0;  // NONE maps to 0 already; never a king
    int attacker = static_cast<int>(pos.movedPiece(m));
    int promo = pos.isPromotion(m) ? SeeValue[static_cast<int>(m.promotionType())] : 0;
    return (victim + promo) * 8 - attacker;
}

Move MovePicker::ScoredList::pickBest() {
    if (index >= moves.size()) return Move(Move::NO_MOVE);
    // Two passes with the same result as one "first highest score" scan: the maximum is a plain
    // reduction the compiler can vectorise, then the first move with that score is taken.
    const int n = static_cast<int>(moves.size());
    int top = scores[index];
    for (int i = index + 1; i < n; ++i) top = std::max(top, scores[i]);
    int best = index;
    while (scores[best] != top) ++best;
    std::swap(moves[index], moves[best]);
    std::swap(scores[index], scores[best]);
    return moves[index++];
}

int MovePicker::quietScore(Move m) const {
    int s = t_.history ? t_.history->get(pos_.sideToMove(), m) : 0;
    if (t_.cont1 || t_.cont2 || t_.cont4) {
        const int pc = static_cast<int>(pos_.pieceOn(m.from()).internal());
        const int to = m.to().index();
        if (t_.cont1) s += (*t_.cont1)[pc][to];
        if (t_.cont2) s += (*t_.cont2)[pc][to];
        if (t_.cont4) s += (*t_.cont4)[pc][to];
    }
    if (t_.lowPly) s += 4 * t_.lowPly->get(ply_, m) / (1 + 2 * ply_);
    return s;
}

// MVV-LVA decides; capture history (FR-13) orders captures within the same MVV-LVA class.
int MovePicker::captureScore(Move m) const {
    return mvvLva(pos_, m) * 16 + (t_.captures ? t_.captures->get(pos_, m) / 256 : 0);
}

MovePicker::MovePicker(const Position& pos, Move ttMove, int ply, const OrderingTables& tables)
    : pos_(pos), ttMove_(ttMove), t_(tables), ply_(ply), stage_(Stage::TT) {
    if (pos_.inCheck()) stage_ = Stage::Evasions;
    if (ttMove_ != Move::NO_MOVE && !pos_.isLegal(ttMove_)) ttMove_ = Move(Move::NO_MOVE);
}

MovePicker::MovePicker(const Position& pos, Move ttMove, bool withChecks)
    : pos_(pos), ttMove_(ttMove), withChecks_(withChecks), stage_(Stage::QTT) {
#ifdef SICE_CHECK_MOVEPICKER
    quiescence_ = true;
#endif
    if (pos_.inCheck()) stage_ = Stage::Evasions;
    if (ttMove_ != Move::NO_MOVE && !pos_.isLegal(ttMove_)) ttMove_ = Move(Move::NO_MOVE);
    // In quiescence the TT move is only used if it belongs to the quiescence move set.
    if (stage_ == Stage::QTT && ttMove_ != Move::NO_MOVE && !tactical(ttMove_) && !(withChecks_ && pos_.givesCheck(ttMove_)))
        ttMove_ = Move(Move::NO_MOVE);
}

// Captures (incl. capture promotions and en passant) plus quiet queen promotions; split by SEE.
void MovePicker::generateCaptures() {
    Movelist caps;
    pos_.legalCaptures(caps);
    for (const auto& m : caps) {
        if (m == ttMove_) continue;
        const int s = captureScore(m);
        if (pos_.seeGe(m, 0)) good_.add(m, s);
        else bad_.add(m, s);
    }
    // Quiet queen promotions belong to the captures stage (SRC-03). chess-library generates them
    // with the quiet moves, so they are built here from the pawns on the 7th rank.
    const Color us = pos_.sideToMove();
    Bitboard pawns = pos_.pieces(PieceType::PAWN, us);
    const int fromRank = us == Color::WHITE ? 6 : 1;
    const int dir = us == Color::WHITE ? 8 : -8;
    while (pawns) {
        const int from = static_cast<int>(pawns.pop());
        if (from / 8 != fromRank) continue;
        const int to = from + dir;
        if (pos_.pieceOn(Square(to)) != Piece::NONE) continue;
        const Move m = Move::make<Move::PROMOTION>(Square(from), Square(to), PieceType::QUEEN);
        if (m == ttMove_ || !pos_.isLegal(m)) continue;
        if (pos_.seeGe(m, 0)) good_.add(m, captureScore(m));
        else bad_.add(m, captureScore(m));
    }
}

Move MovePicker::pick() {
    lastBad_ = false;
    while (true) {
        switch (stage_) {
            // ---- main search ----
            case Stage::TT:
                stage_ = Stage::GenCaptures;
                if (ttMove_ != Move::NO_MOVE) return ttMove_;
                break;
            case Stage::GenCaptures:
                generateCaptures();
                stage_ = Stage::GoodCaptures;
                break;
            case Stage::GoodCaptures: {
                const Move m = good_.pickBest();
                if (m != Move::NO_MOVE) return m;
                stage_ = Stage::Killer1;
                break;
            }
            case Stage::Killer1:
            case Stage::Killer2: {
                const bool first = stage_ == Stage::Killer1;
                stage_ = first ? Stage::Killer2 : Stage::Counter;
                if (!t_.killers) break;
                const Move k = t_.killers->moves[ply_][first ? 0 : 1];
                if (k == Move::NO_MOVE || k == ttMove_ || (!first && k == killer1_)) break;
                if (pos_.isCapture(k) || pos_.isPromotion(k) || !pos_.isLegal(k)) break;
                if (first) killer1_ = k;
                else killer2_ = k;
                return k;
            }
            case Stage::Counter: {
                stage_ = Stage::GenQuiets;
                const Move c = t_.counterMove;
                if (c == Move::NO_MOVE || c == ttMove_ || c == killer1_ || c == killer2_) break;
                if (pos_.isCapture(c) || pos_.isPromotion(c) || !pos_.isLegal(c)) break;
                counter_ = c;
                return c;
            }
            case Stage::GenQuiets: {
                Movelist qs;
                pos_.legalQuiets(qs);
                for (const auto& m : qs) {
                    if (m == ttMove_ || m == killer1_ || m == killer2_ || m == counter_ || isQueenPromotion(m)) continue;
                    if (pos_.isPromotion(m)) late_.add(m, 0);  // under-promotions last
                    else quiets_.add(m, quietScore(m));
                }
                stage_ = Stage::Quiets;
                break;
            }
            case Stage::Quiets: {
                const Move m = quiets_.pickBest();
                if (m != Move::NO_MOVE) return m;
                stage_ = Stage::BadCaptures;
                break;
            }
            case Stage::BadCaptures: {
                const Move m = bad_.pickBest();
                if (m != Move::NO_MOVE) {
                    lastBad_ = true;
                    return m;
                }
                stage_ = Stage::Late;
                break;
            }
            case Stage::Late: {
                const Move m = late_.pickBest();
                if (m != Move::NO_MOVE) return m;
                stage_ = Stage::Done;
                break;
            }

            // ---- quiescence ----
            case Stage::QTT:
                stage_ = Stage::QGenCaptures;
                if (ttMove_ != Move::NO_MOVE) return ttMove_;
                break;
            case Stage::QGenCaptures:
                generateCaptures();
                stage_ = Stage::QGoodCaptures;
                break;
            case Stage::QGoodCaptures: {
                const Move m = good_.pickBest();
                if (m != Move::NO_MOVE) return m;
                stage_ = withChecks_ ? Stage::QGenChecks : Stage::QBadCaptures;
                break;
            }
            case Stage::QGenChecks: {
                Movelist qs;
                pos_.legalQuietChecks(qs);
                for (const auto& m : qs)
                    if (m != ttMove_ && !isQueenPromotion(m)) quiets_.add(m, 0);
                stage_ = Stage::QChecks;
                break;
            }
            case Stage::QChecks: {
                const Move m = quiets_.pickBest();
                if (m != Move::NO_MOVE) return m;
                stage_ = Stage::QBadCaptures;
                break;
            }
            case Stage::QBadCaptures: {
                const Move m = bad_.pickBest();
                if (m != Move::NO_MOVE) {
                    lastBad_ = true;
                    return m;
                }
                stage_ = Stage::Done;
                break;
            }

            // ---- in check: all evasions in one list, ordered as before ----
            case Stage::Evasions: {
                Movelist all;
                pos_.legalMoves(all);
                for (const auto& m : all) {
                    int s;
                    if (m == ttMove_) s = 30000000;
                    else if (tactical(m)) s = (pos_.seeGe(m, 0) ? 20000000 : -20000000) + captureScore(m);
                    else if (t_.killers && m == t_.killers->moves[ply_][0]) s = 19000000;
                    else if (t_.killers && m == t_.killers->moves[ply_][1]) s = 18000000;
                    else if (m == t_.counterMove) s = 17000000;
                    else if (pos_.isPromotion(m)) s = -20001000;
                    else s = quietScore(m);
                    quiets_.add(m, s);
                }
                stage_ = Stage::EvasionPick;
                break;
            }
            case Stage::EvasionPick: {
                const int i = quiets_.index;
                const Move m = quiets_.pickBest();
                if (m == Move::NO_MOVE) {
                    stage_ = Stage::Done;
                    break;
                }
                lastBad_ = tactical(m) && quiets_.scores[i] < 0;
                return m;
            }
            case Stage::Done:
                return Move(Move::NO_MOVE);
        }
    }
}

#ifdef SICE_CHECK_MOVEPICKER
namespace {
std::atomic<std::uint64_t> checkedNodes{0}, completeNodes{0}, checkedMoves{0};

bool contains(const Movelist& list, Move m) { return std::find(list.begin(), list.end(), m) != list.end(); }
}  // namespace

// Every delivered move must be legal and new. When the picker is exhausted, no move may be
// missing: all legal moves in the main search and in check; captures, queen promotions and
// (withChecks) quiet checks in quiescence. Nodes left early get only the first two checks.
void MovePicker::check(Move m) {
    if (!checkStarted_) {
        checkStarted_ = true;
        pos_.legalMoves(legal_);
        ++checkedNodes;
    }
    if (m != Move::NO_MOVE) {
        if (!contains(legal_, m)) checkFailed("illegal move", m);
        if (contains(delivered_, m)) checkFailed("move delivered twice", m);
        delivered_.add(m);
        ++checkedMoves;
        return;
    }
    if (checkDone_) return;
    checkDone_ = true;
    ++completeNodes;
    const bool allMoves = !quiescence_ || pos_.inCheck();
    for (const auto& l : legal_) {
        const bool expected = allMoves || tactical(l) || (withChecks_ && pos_.givesCheck(l));
        const bool found = contains(delivered_, l);
        if (expected && !found) checkFailed("move missing", l);
        if (!expected && found) checkFailed("move does not belong to quiescence", l);
    }
}

void MovePicker::checkFailed(const char* what, Move m) const {
    out::line(std::string("info string error: MovePicker check: ") + what + ": " + pos_.toUci(m) + " (" +
              (quiescence_ ? "quiescence" : "main search") + ") fen " + pos_.fen());
    std::_Exit(1);  // other search threads may still run: no destructors
}

std::string movePickerCheckSummary() {
    return "MovePicker check: " + std::to_string(checkedNodes) + " nodes, " + std::to_string(completeNodes) +
           " complete, " + std::to_string(checkedMoves) + " moves, no errors";
}
#endif

}  // namespace sice
