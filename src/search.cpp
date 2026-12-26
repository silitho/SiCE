// SiCE – layer 4: search.
// Iterative deepening with aspiration windows, Principal Variation Search, quiescence search on
// captures and checks, shared lock-free TT, Lazy SMP. Pruning and extensions of version 1:
// NMP, LMR (history/PV/improving), futility pruning, reverse futility pruning, razoring,
// late move pruning, mate distance pruning, check extension, SEE pruning (search and qsearch).
#include "search.h"
#include "matesolver.h"
#include "taunt.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <initializer_list>
#include <iomanip>
#include <sstream>

#include "evaluate.h"
#include "params.h"
#include "syzygy.h"
#include "bitbase.h"
#include "sysmem.h"
#include "tune.h"
#include "output.h"
#include "tt.h"

namespace sice {

// Compile-time switches for each pruning / extension technique (SPEC SRC-02).
namespace feature {
constexpr bool NullMove = true;
constexpr bool NullMoveVerification = true;  // FR-90
constexpr bool LMR = true;
constexpr bool Futility = true;
constexpr bool ReverseFutility = true;
constexpr bool Razoring = true;
constexpr bool LateMovePruning = true;
constexpr bool MateDistancePruning = true;
constexpr bool CheckExtension = true;
constexpr bool CastlingExtension = true;      // FR-91
constexpr bool PassedPawnExtension = true;    // FR-91
constexpr bool LastCaptureExtension = true;   // FR-91
constexpr bool SeePruning = true;
constexpr bool AspirationWindows = true;
constexpr bool UpcomingRepetition = true;     // FR-16
constexpr bool ThreadVoting = true;  // FR-92
constexpr bool TtPv = true;          // FR-93
constexpr bool CounterMoves = true;         // FR-09
constexpr bool ContinuationHistory = true;  // FR-09
constexpr bool CaptureHistory = true;       // FR-13
constexpr bool SingularExtension = true;    // FR-10, with multi-cut
constexpr bool ProbCut = true;              // FR-11
constexpr bool InternalIterativeReduction = true;  // FR-12
constexpr bool CorrectionHistory = true;    // FR-15
// FR-156: further correction tables, added to the one by pawn structure; each needs CorrectionHistory.
constexpr bool NonPawnCorrection = true;       // by the pieces (without pawns) of each colour
constexpr bool MinorCorrection = true;         // by the knights, bishops and kings of both colours
constexpr bool ContinuationCorrection = true;  // by the last two moves
// ME-119: the next four switches deepen the search (+0.8 plies at 800k nodes) but were Elo-neutral
// in 600 games (+13 +- 29, then -8 +- 27), so they stay off.
constexpr bool CheckExtensionSeeSafe = false;  // ME-119: only checks that do not lose material
constexpr bool CaptureLmr = false;            // ME-119: late losing or poor captures are reduced
constexpr bool TtCaptureReduction = false;    // ME-119: quiets reduced more after a capture TT move
constexpr bool HistoryPruning = false;        // ME-119: quiets with a very bad history are pruned at low depth
// ME-129..ME-131: further techniques from the third competitor comparison; each is measured in
// self-play and only switched on if it gains.
constexpr bool RootFailHighReduction = true;  // ME-129: re-search a root fail high with less depth
constexpr bool DoubleExtension = true;        // ME-130: clearly singular TT move outside the PV, +2
constexpr bool HistoryExtension = false;      // ME-130: TT move with a very high history at depth >= 8
constexpr bool RecaptureExtension = false;    // ME-130: recapture on the same square in PV nodes
constexpr bool FallingEvalTime = true;        // ME-131: more time when the score falls
constexpr bool NodeShareTime = false;         // FR-157: more time when the best move got few of the nodes
constexpr bool FiftyMoveDamping = false;      // ME-127: scale the evaluation down as the 50-move counter grows
constexpr bool DynamicContempt = true;        // ME-128: contempt follows the score of the last iteration
// ME-174, ME-175: candidates from the architecture comparison (Ethereal, Igel, Berserk).
constexpr bool NullMoveEval = false;          // ME-174: static eval after a null move from the parent's
constexpr bool CounterMovePruning = false;    // ME-175: prune quiets with a bad counter/follow-up history
constexpr bool ContHist4 = false;  // ME-182 (SF11): continuation history of the own move four plies
                                   // back in move ordering, LMR statistics and the history update; off: -20 +- 28 Elo
// FR-158 (SPEC EXT-92): small refinements after Stockfish 15 to 17. No measurable gain in 4000 games
// each at 6000 nodes per move (+-9 to 10 Elo), nor for the first two together with HindsightDepth.
constexpr bool FailHighBlend = false;      // fail-high scores are moved towards beta
constexpr bool TtCutoffHistory = false;    // a quiet TT move that causes a TT cutoff gets a history bonus
constexpr bool LowPlyHistory = false;      // own history of the first plies in move ordering
constexpr bool HindsightDepth = false;     // depth adjusted after a reduced move, by the change of the evaluation
// FR-148 (SPEC EXT-93): Lazy SMP after Stockfish 11. Only searches with several threads change.
// No gain with 4 threads at 0.6 s + 0.025 s: -31 +- 27, -20 +- 25 (350 games each) and +1 +- 13 Elo
// (1400 games) in this order, the first two together -9 +- 27 (300 games).
constexpr bool Breadcrumbs = false;        // moves are reduced more where another thread is at work
constexpr bool HelpersAllDepths = false;   // the helper threads search every depth instead of three out of four
constexpr bool SharedInstability = false;  // soft time limit from the best move changes of all threads
}  // namespace feature

namespace {

// ME-174: tempo bonus of the side to move, tapered like the evaluation (24 = opening).
int tempoBonus(const Position& pos) {
    const int phase = std::min(24, static_cast<int>(pos.pieces(PieceType::KNIGHT).count() + pos.pieces(PieceType::BISHOP).count() +
                                                    2 * pos.pieces(PieceType::ROOK).count() + 4 * pos.pieces(PieceType::QUEEN).count()));
    return (evalParams.tempoMg * phase + evalParams.tempoEg * (24 - phase)) / 24;
}

// FR-91: a pawn on `sq` is passed if no enemy pawn stands in front of it on its own or an
// adjacent file.
bool pawnPassedAt(const Position& pos, Color us, Square sq) {
    const int file = static_cast<int>(sq.file());
    const int rank = static_cast<int>(sq.rank());
    Bitboard them = pos.pieces(PieceType::PAWN, ~us);
    while (them) {
        const Square t(static_cast<int>(them.pop()));
        const int tf = static_cast<int>(t.file());
        const int tr = static_cast<int>(t.rank());
        if (std::abs(tf - file) <= 1 && (us == Color::WHITE ? tr > rank : tr < rank)) return false;
    }
    return true;
}

// FR-91: non-pawn material of both sides (SeeValue scale).
int nonPawnMaterial(const Position& pos) {
    return SeeValue[1] * pos.pieces(PieceType::KNIGHT).count() + SeeValue[2] * pos.pieces(PieceType::BISHOP).count() +
           SeeValue[3] * pos.pieces(PieceType::ROOK).count() + SeeValue[4] * pos.pieces(PieceType::QUEEN).count();
}

// FR-158: history bonus for a move that causes a cutoff at this depth.
int historyBonus(int depth) { return std::min(depth * depth * 16, 1600); }

// FR-158: how far a score lies above beta is less certain than the cutoff itself, so the score is
// averaged with beta (weight : 1). Mate and tablebase scores stay. Only in the main search: blending in
// quiescence and reverse futility pruning as well lost 25 +- 12 Elo.
int blendFailHigh(int score, int beta, int weight) {
    if (!feature::FailHighBlend || score <= beta || score >= VALUE_TB_WIN_IN_MAX_PLY || beta <= -VALUE_TB_WIN_IN_MAX_PLY) return score;
    return (score * weight + beta) / (weight + 1);
}

// FR-148: marks a node near the root as being searched by this thread. marked() tells whether another
// thread was already at work there. The entries are hints: relaxed atomics, collisions do no harm.
class BreadcrumbHolder {
   public:
    BreadcrumbHolder(Breadcrumb* entry, const Worker* self, Key key) {
        if (!entry) return;
        const Worker* const owner = entry->owner.load(std::memory_order_relaxed);
        if (!owner) {
            entry->owner.store(self, std::memory_order_relaxed);
            entry->key.store(key, std::memory_order_relaxed);
            held_ = entry;
        } else if (owner != self && entry->key.load(std::memory_order_relaxed) == key) {
            marked_ = true;
        }
    }
    ~BreadcrumbHolder() {
        if (held_) held_->owner.store(nullptr, std::memory_order_relaxed);
    }
    BreadcrumbHolder(const BreadcrumbHolder&) = delete;
    BreadcrumbHolder& operator=(const BreadcrumbHolder&) = delete;
    bool marked() const { return marked_; }

   private:
    Breadcrumb* held_ = nullptr;
    bool marked_ = false;
};

int scoreToTT(int s, int ply) {
    if (s >= VALUE_TB_WIN_IN_MAX_PLY) return s + ply;
    if (s <= -VALUE_TB_WIN_IN_MAX_PLY) return s - ply;
    return s;
}

int scoreFromTT(int s, int ply) {
    if (s >= VALUE_TB_WIN_IN_MAX_PLY) return s - ply;
    if (s <= -VALUE_TB_WIN_IN_MAX_PLY) return s + ply;
    return s;
}

}  // namespace

std::string scoreToUci(int score) {
    if (score >= VALUE_MATE_IN_MAX_PLY) return "mate " + std::to_string((VALUE_MATE - score + 1) / 2);
    if (score <= -VALUE_MATE_IN_MAX_PLY) return "mate " + std::to_string(-(VALUE_MATE + score) / 2);
    return "cp " + std::to_string(score);
}

// SiCE's win-rate model (FR-117, SPEC EXT-41/EXT-53), fitted on SiCE self-play games: the chance
// to win is 1 / (1 + exp((a - x) / b)) for a score of x cp, with a and b cubic polynomials in
// m = min(MAX, game ply) / 64. a is the score with a 50 % win chance.
namespace {
constexpr double WDL_A[4] = {18.94778672, -1.30417379, 11.02244471, 82.69127513};
constexpr double WDL_B[4] = {11.97683806, -13.80931661, -21.19561386, 97.22071071};
constexpr int WDL_MAX_PLY = 160;

double wdlParam(const double (&c)[4], int ply) {
    const double m = std::clamp(ply, 0, WDL_MAX_PLY) / 64.0;
    return ((c[0] * m + c[1]) * m + c[2]) * m + c[3];
}
}  // namespace

static int winRatePerMille(int cp, int ply) {
    const double a = wdlParam(WDL_A, ply), b = wdlParam(WDL_B, ply);
    const double x = std::clamp(static_cast<double>(cp), -2000.0, 2000.0);
    return static_cast<int>(0.5 + 1000 / (1 + std::exp((a - x) / b)));
}

int normalizedScore(int score, int ply) {
    if (std::abs(score) >= VALUE_TB_WIN_IN_MAX_PLY) return score;
    const double v = std::round(score * 100.0 / wdlParam(WDL_A, ply));
    return static_cast<int>(std::clamp(v, -double(VALUE_TB_WIN_IN_MAX_PLY - 1), double(VALUE_TB_WIN_IN_MAX_PLY - 1)));
}

std::string wdlToUci(int score, int ply) {
    int w, l;
    if (score >= VALUE_MATE_IN_MAX_PLY) w = 1000, l = 0;
    else if (score <= -VALUE_MATE_IN_MAX_PLY) w = 0, l = 1000;
    else w = winRatePerMille(score, ply), l = winRatePerMille(-score, ply);
    return std::to_string(w) + " " + std::to_string(1000 - w - l) + " " + std::to_string(l);
}

// ---------------------------------------------------------------------------------------------
// Worker

Worker::Worker(SearchManager& mgr, int id)
    : mgr_(mgr), tt_(mgr.tt()), id_(id), contHist_(std::make_unique<ContinuationHistory>()), corrHist_(std::make_unique<int[]>(2 * CORR_SIZE)) {
    if (feature::NonPawnCorrection) nonPawnCorr_.resize(4 * CORR_SIZE);
    if (feature::MinorCorrection) minorCorr_.resize(2 * CORR_SIZE);
    if (feature::ContinuationCorrection) contCorr_.resize(CONT_CORR_SLOTS * CONT_CORR_SLOTS);
    clear();
}

void Worker::clear() {
    killers_.clear();
    history_.clear();
    contHist_->clear();
    counterMoves_.clear();
    captureHistory_.clear();
    std::fill(corrHist_.get(), corrHist_.get() + 2 * CORR_SIZE, 0);
    std::fill(nonPawnCorr_.begin(), nonPawnCorr_.end(), 0);
    std::fill(minorCorr_.begin(), minorCorr_.end(), 0);
    std::fill(contCorr_.begin(), contCorr_.end(), 0);
}

// Correction history (FR-15): the static evaluation tends to miss the same things in similar
// pawn structures, so the average difference between search result and static evaluation is
// kept per (side to move, pawn structure) and added to the evaluation.
int& Worker::corrEntry() {
    std::uint64_t k = pos_.pieces(PieceType::PAWN, Color::WHITE).getBits() * 0x9E3779B97F4A7C15ULL ^
                      pos_.pieces(PieceType::PAWN, Color::BLACK).getBits();
    k ^= k >> 31;
    k *= 0xBF58476D1CE4E5B9ULL;
    k ^= k >> 29;
    const int stm = pos_.sideToMove() == Color::WHITE ? 0 : 1;
    return corrHist_[stm * CORR_SIZE + static_cast<int>(k & (CORR_SIZE - 1))];
}

// Hash of bitboards for a table index: mixes them one after the other.
static std::uint64_t corrKey(std::initializer_list<Bitboard> boards) {
    std::uint64_t k = 0;
    for (Bitboard b : boards) {
        k = (k ^ b.getBits()) * 0x9E3779B97F4A7C15ULL;
        k ^= k >> 32;
    }
    return k;
}

// FR-156: further tables with the same kind of entries, by the pieces (without pawns) of each
// colour, by the minor pieces and kings of both colours, and by the last two moves.
int& Worker::nonPawnCorrEntry(Color c) {
    const std::uint64_t k = corrKey({pos_.pieces(PieceType::KNIGHT, c), pos_.pieces(PieceType::BISHOP, c),
                                     pos_.pieces(PieceType::ROOK, c), pos_.pieces(PieceType::QUEEN, c),
                                     pos_.pieces(PieceType::KING, c)});
    const int table = (c == Color::WHITE ? 0 : 2) + (pos_.sideToMove() == Color::WHITE ? 0 : 1);
    return nonPawnCorr_[table * CORR_SIZE + static_cast<int>(k & (CORR_SIZE - 1))];
}

int& Worker::minorCorrEntry() {
    const Color w = Color::WHITE, b = Color::BLACK;
    const std::uint64_t k = corrKey({pos_.pieces(PieceType::KNIGHT, w), pos_.pieces(PieceType::KNIGHT, b),
                                     pos_.pieces(PieceType::BISHOP, w), pos_.pieces(PieceType::BISHOP, b),
                                     pos_.pieces(PieceType::KING, w), pos_.pieces(PieceType::KING, b)});
    return minorCorr_[(pos_.sideToMove() == w ? 0 : 1) * CORR_SIZE + static_cast<int>(k & (CORR_SIZE - 1))];
}

int& Worker::contCorrEntry(int ply) {
    // Piece and target square of the move made at ply p; "no move" and null moves share one slot.
    auto slot = [&](int p) {
        const int pc = movedPiece_[p + 2];   // 12 before the root
        return p >= 0 && pc < 12 ? pc * 64 + currentMove_[p].to().index() : 12 * 64;
    };
    return contCorr_[slot(ply - 1) * CONT_CORR_SLOTS + slot(ply - 2)];
}

int Worker::correctedEval(int raw, int ply) {
    if (!feature::CorrectionHistory || std::abs(raw) >= VALUE_TB_WIN_IN_MAX_PLY) return raw;
    constexpr bool pawnAlone = !feature::NonPawnCorrection && !feature::MinorCorrection && !feature::ContinuationCorrection;
    int sum = (pawnAlone ? CORR_WEIGHT_PAWN_ALONE : CORR_WEIGHT_PAWN) * corrEntry();
    if (feature::NonPawnCorrection) sum += CORR_WEIGHT_NONPAWN * (nonPawnCorrEntry(Color::WHITE) + nonPawnCorrEntry(Color::BLACK));
    if (feature::MinorCorrection) sum += CORR_WEIGHT_MINOR * minorCorrEntry();
    if (feature::ContinuationCorrection) sum += CORR_WEIGHT_CONT * contCorrEntry(ply);
    return std::clamp(raw + sum / (64 * CORR_GRAIN), -VALUE_TB_WIN_IN_MAX_PLY + 1, VALUE_TB_WIN_IN_MAX_PLY - 1);
}

void Worker::updateCorrection(int raw, int best, int depth, int ply) {
    const int weight = std::min(depth + 1, 16);
    const int target = std::clamp(best - raw, -CORR_MAX / CORR_GRAIN, CORR_MAX / CORR_GRAIN) * CORR_GRAIN;
    auto update = [&](int& e) { e = std::clamp((e * (256 - weight) + target * weight) / 256, -CORR_MAX, CORR_MAX); };
    update(corrEntry());
    if (feature::NonPawnCorrection) {
        update(nonPawnCorrEntry(Color::WHITE));
        update(nonPawnCorrEntry(Color::BLACK));
    }
    if (feature::MinorCorrection) update(minorCorrEntry());
    if (feature::ContinuationCorrection) update(contCorrEntry(ply));
}

// Continuation row of the move made at ply (before it is made); null moves use the empty row.
void Worker::setContRow(int ply, Move m) {
    if (m == Move::NULL_MOVE || m == Move::NO_MOVE) {
        contRow_[ply + 2] = contHist_->row(12, 0);
        movedPiece_[ply + 2] = 12;
    } else {
        const int pc = static_cast<int>(pos_.pieceOn(m.from()).internal());
        contRow_[ply + 2] = contHist_->row(pc, m.to().index());
        movedPiece_[ply + 2] = pc;
    }
}

// FR-158: history bonus for the quiet move that causes a TT cutoff; the node has no move loop.
void Worker::rewardQuiet(Move m, int ply, int bonus) {
    history_.update(pos_.sideToMove(), m, bonus);
    if (feature::LowPlyHistory) lowPlyHistory_.update(ply, m, bonus);
    if (!feature::ContinuationHistory) return;
    ContinuationHistory::Row* const emptyRow = contHist_->row(12, 0);
    const int pc = static_cast<int>(pos_.pieceOn(m.from()).internal());
    for (ContinuationHistory::Row* row : {contRow_[ply + 1], contRow_[ply]})
        if (row != emptyRow) gravityUpdate((*row)[pc][m.to().index()], bonus);
}

void Worker::startSearch(const Position& root, const std::vector<Move>& moves) {
    nmpMinPly_ = 0;
    lastMateLine_.clear();
    fortressScores_.clear();
    fortressFrom_ = 1;
    fortressHint_ = VALUE_NONE;
    progressSide_ = -1;
    progressGivenUp_ = false;
    tactical_ = mgr_.tacticalThread(id_);
    pos_ = root;
    rootColor_ = root.sideToMove();
    rootMoves.clear();
    for (Move m : moves) rootMoves.emplace_back(m);
    // Variety (FR-102, SPEC EXT-15): each root move gets a random bonus of 0..Variety cp, fixed
    // for this search and reproducible from RandomSeed (game seed), position and move. Only
    // with MultiPV 1, so that analysis lines keep exact scores.
    if (mgr_.settings.variety > 0 && mgr_.settings.multiPV == 1) {
        for (auto& rm : rootMoves) {
            std::uint64_t h = mgr_.settings.randomSeed ^ root.key() ^ (static_cast<std::uint64_t>(rm.move.move()) * 0x9E3779B97F4A7C15ULL);
            h = (h ^ (h >> 30)) * 0xBF58476D1CE4E5B9ULL;
            h = (h ^ (h >> 27)) * 0x94D049BB133111EBULL;
            h ^= h >> 31;
            rm.varietyBonus = static_cast<int>(h % static_cast<std::uint64_t>(mgr_.settings.variety + 1));
        }
    }
    nodes.store(0, std::memory_order_relaxed);
    tbHits.store(0, std::memory_order_relaxed);
    bestMoveChanges.store(0, std::memory_order_relaxed);
    completedDepth = 0;
    seldepth = 0;
    killers_.clear();
    for (auto& m : currentMove_) m = Move(Move::NO_MOVE);
    for (auto& m : excludedMove_) m = Move(Move::NO_MOVE);
    for (auto& r : contRow_) r = contHist_->row(12, 0);
    for (auto& p : movedPiece_) p = 12;
    if (feature::LowPlyHistory) lowPlyHistory_.clear();
    for (auto& e : reduction_) e = 0;
    for (auto& e : staticEval_) e = VALUE_NONE;
    for (auto& e : nullEval_) e = VALUE_NONE;
    evalCache_.programSide = root.sideToMove();
    evalCache_.checkVersion();

    // LMR table; Selectivity (Rodent default 175) scales the reductions, the option Reduction
    // (FR-95) further in percent. Computed in integers from rounded logarithms, so that the
    // table (and the bench node count) does not depend on compiler, FMA contraction or libm.
    static const auto lnTable = [] {
        std::array<std::int64_t, 64> t{};
        for (int i = 1; i < 64; ++i) t[i] = std::llround(std::log(i) * 1024.0);
        return t;
    }();
    const std::int64_t sel = std::max(10, mgr_.settings.selectivity);
    const std::int64_t red = mgr_.settings.reduction;
    for (int d = 0; d < 64; ++d)
        for (int m = 0; m < 64; ++m) {
            if (d == 0 || m == 0) {
                reductions_[d][m] = 0;
                continue;
            }
            // (0.75 + ln d * ln m / 2.25) in thousandths (LmrBase / 1000, LmrDivisor / 1000;
            // the logarithms are scaled by 1024)
            const std::int64_t milli = tune::LmrBase + lnTable[d] * lnTable[m] * 1000 /
                                                           (static_cast<std::int64_t>(tune::LmrDivisor) * 1048576 / 1000);
            reductions_[d][m] = static_cast<int>(milli * sel * red / (175 * 100) / 1000);
        }
}

// Iteration 1 is always completed, even after stop/quit or a node limit, so that every search
// reports at least one info line and a searched bestmove (SPEC UCI-12, ME-50).
bool Worker::stopped() const { return rootDepth_ > 1 && mgr_.stopFlag.load(std::memory_order_relaxed); }

int Worker::drawValue() const {
    // Armageddon (FR-101, SPEC EXT-14): a draw counts as a loss for the side that must win.
    if (mgr_.settings.armageddon != 0) {
        const Color mustWin = mgr_.settings.armageddon == 1 ? Color::WHITE : Color::BLACK;
        return pos_.sideToMove() == mustWin ? -ARMAGEDDON_DRAW : ARMAGEDDON_DRAW;
    }
    // Contempt: a draw is worth -Contempt from SiCE's point of view (SPEC DRW-05).
    // White Contempt (FR-119): from White's point of view instead of SiCE's.
    const int c = mgr_.settings.contempt + dynContempt_;
    const Color own = mgr_.settings.whiteContempt ? Color::WHITE : rootColor_;
    return pos_.sideToMove() == own ? -c : c;
}

// ME-174: after a null move the parent stored the derived evaluation in nullEval_.
int Worker::nodeEval(int ply) {
    if (feature::NullMoveEval && ply > 0 && currentMove_[ply - 1] == Move::NULL_MOVE && nullEval_[ply] != VALUE_NONE)
        return nullEval_[ply];
    return evaluateNode();
}

int Worker::evaluateNode() {
    int v = evaluate(pos_, &evalCache_);
    // ME-127 (Stockfish 11 scale factor): after 12 reversible plies the score shrinks by 1/64 per
    // 4 further plies, so SiCE prefers progress (pawn move, capture) over shuffling.
    if (feature::FiftyMoveDamping) {
        const int hmc = pos_.halfmoveClock();
        if (hmc > 12) v = v * std::max(0, 64 - (hmc - 12) / 4) / 64;
    }
    // Built-in bitbases (FR-105): a known draw scores as a draw; a known win or loss moves the
    // score by KNOWN_WIN, and the evaluation still guides the way to it.
    if (mgr_.settings.useBitbases && !mgr_.swindleActive() && pos_.pieceCount() <= bitbase::MAX_PIECES) {
        const int b = bitbase::probe(pos_);
        if (b == 0) return drawValue();
        if (b == 2) v = std::max(v, 0) + bitbase::KNOWN_WIN;
        else if (b == -2) v = std::min(v, 0) - bitbase::KNOWN_WIN;
    }
    if (mgr_.settings.evalBlur > 0) {
        const int off = evalBlurOffset(pos_.key(), mgr_.settings.randomSeed, mgr_.settings.evalBlur);
        v += pos_.sideToMove() == Color::WHITE ? off : -off;
    }
    return std::clamp(v, -VALUE_TB_WIN_IN_MAX_PLY + 1, VALUE_TB_WIN_IN_MAX_PLY - 1);
}

void Worker::updatePv(int ply, Move m) {
    pv_[ply][ply] = m;
    for (int i = ply + 1; i < pvLen_[ply + 1]; ++i) pv_[ply][i] = pv_[ply + 1][i];
    pvLen_[ply] = std::max(pvLen_[ply + 1], ply + 1);
}

void Worker::checkTime() {
    if (id_ != 0) return;
    const auto& lim = mgr_.limits;
    if (lim.nodes && mgr_.totalNodes() >= lim.nodes) {
        mgr_.stopFlag.store(true);
        return;
    }
    if ((nodes.load(std::memory_order_relaxed) & 1023) != 0 && mgr_.settings.npsLimit == 0) return;

    // NpsLimit: throttle by sleeping until the node budget allows the next node.
    // As in Rodent IV the limit applies from root depth 2 on, so a move is always available.
    if (mgr_.settings.npsLimit > 0 && rootDepth_ > 1) {
        const std::uint64_t n = nodes.load(std::memory_order_relaxed);
        while (!stopped()) {
            const TimePoint expected = static_cast<TimePoint>(n * 1000 / static_cast<std::uint64_t>(mgr_.settings.npsLimit));
            const TimePoint el = mgr_.elapsed();
            if (el >= expected) break;
            std::this_thread::sleep_for(std::chrono::milliseconds(std::min<TimePoint>(5, expected - el)));
            if (mgr_.timeLimits.active && !mgr_.ponderMode.load() && mgr_.tmElapsed() >= mgr_.iterationLimit(rootDepth_))
                mgr_.stopFlag.store(true);
        }
    }

    // Acquire: after ponderhit() the new start time must be visible here, or the time spent
    // pondering would count and end the search at once (ME-268).
    if (mgr_.ponderMode.load(std::memory_order_acquire)) return;
    if (mgr_.timeLimits.active && mgr_.tmElapsed() >= mgr_.iterationLimit(rootDepth_)) mgr_.stopFlag.store(true);
}

void Worker::reportBestLine() {
    pvIdx_ = 0;
    reportPv(std::max(completedDepth, 1), -VALUE_INF, VALUE_INF, 0, true);
}

void Worker::reportPv(int depth, int alpha, int beta, int onlyIdx, bool force) {
    if (mgr_.silent()) return;
    if (!force && depth < mgr_.settings.minimalReporting) return;
    if (mgr_.xboard()) {
        reportXboard(depth, alpha, beta, onlyIdx);
        return;
    }
    const TimePoint ms = mgr_.elapsed();
    const std::uint64_t n = mgr_.totalNodes();
    const std::uint64_t nps = n * 1000 / static_cast<std::uint64_t>(std::max<TimePoint>(1, ms));
    const int multiPV = std::min<int>(mgr_.settings.multiPV, static_cast<int>(rootMoves.size()));
    if (!mgr_.settings.printPv) return;  // PrintPv off (Rodent option, FR-56)
    const int hashfull = tt_.hashfull();
    const int bestShown = 0 <= pvIdx_ ? rootMoves[0].score : rootMoves[0].previousScore;
    for (int i = 0; i < multiPV; ++i) {
        if (onlyIdx >= 0 && i != onlyIdx) continue;
        const bool updated = i <= pvIdx_;
        // MultiPV_cp (FR-116): lines more than this much worse than the best are not shown.
        if (i > 0 && mgr_.settings.multiPvCp > 0 && std::abs(bestShown) < VALUE_TB_WIN_IN_MAX_PLY &&
            (updated ? rootMoves[i].score : rootMoves[i].previousScore) < bestShown - mgr_.settings.multiPvCp)
            continue;
        const int d = updated ? depth : depth - 1;
        if (d < 1) continue;
        int v = updated ? rootMoves[i].score : rootMoves[i].previousScore;
        if (v == -VALUE_INF) continue;
        // Show the score without the Variety bonus (FR-102).
        if (std::abs(v) < VALUE_TB_WIN_IN_MAX_PLY) v -= rootMoves[i].varietyBonus;
        // Root in the tablebases: show the TB result unless the search found a mate.
        const int rootTb = mgr_.rootTbWdl();
        if (rootTb != SearchManager::NO_TB && std::abs(v) < VALUE_MATE_IN_MAX_PLY) {
            if (rootTb == 2) v = VALUE_TB_WIN - 1;
            else if (rootTb == -2) v = -VALUE_TB_WIN + 1;
            else v = rootTb;  // draw (0), cursed win (1), blessed loss (-1)
        }
        const int gamePly = 2 * (pos_.fullmoveNumber() - 1) + (pos_.sideToMove() == Color::BLACK ? 1 : 0);
        std::ostringstream os;
        os << "info depth " << d << " seldepth " << std::max(d, rootMoves[i].seldepth) << " multipv " << (i + 1)
           << " score " << scoreToUci(mgr_.settings.normalizeEval ? normalizedScore(v, gamePly) : v);
        if (mgr_.settings.showWdl) os << " wdl " << wdlToUci(v, gamePly);
        if (i == pvIdx_ && onlyIdx >= 0) {
            if (v >= beta) os << " lowerbound";
            else if (v <= alpha) os << " upperbound";
        }
        os << " nodes " << n << " nps " << nps << " hashfull " << hashfull << " tbhits " << mgr_.totalTbHits()
           << " time " << ms << " pv";
        for (Move m : rootMoves[i].pv) os << ' ' << pos_.toUciOut(m);
        out::line(os.str());
    }
}

// XBoard thinking output (FR-110, SPEC EXT-23): "<depth> <score> <time in cs> <nodes> <pv in SAN>",
// first line only, no aspiration window bounds. Mate scores as 100000 + moves (negative: mated).
std::string formatScore(int v) {
    char buf[32];
    if (v >= VALUE_MATE_IN_MAX_PLY) std::snprintf(buf, sizeof(buf), "#%d", (VALUE_MATE - v + 1) / 2);
    else if (v <= -VALUE_MATE_IN_MAX_PLY) std::snprintf(buf, sizeof(buf), "-#%d", (VALUE_MATE + v) / 2);
    else std::snprintf(buf, sizeof(buf), "%+.2f", v / 100.0);
    return buf;
}

void Worker::reportXboard(int depth, int alpha, int beta, int onlyIdx) {
    if (!mgr_.xboardPost() || rootMoves.empty()) return;
    if (onlyIdx > 0) return;
    int v = rootMoves[0].score;
    if (v == -VALUE_INF) return;
    if (onlyIdx >= 0 && (v >= beta || v <= alpha)) return;
    if (std::abs(v) < VALUE_TB_WIN_IN_MAX_PLY) v -= rootMoves[0].varietyBonus;
    if (mgr_.settings.normalizeEval)
        v = normalizedScore(v, 2 * (pos_.fullmoveNumber() - 1) + (pos_.sideToMove() == Color::BLACK ? 1 : 0));
    int score = v;
    if (v >= VALUE_MATE_IN_MAX_PLY) score = 100000 + (VALUE_MATE - v + 1) / 2;
    else if (v <= -VALUE_MATE_IN_MAX_PLY) score = -100000 - (VALUE_MATE + v) / 2;
    std::ostringstream os;
    if (mgr_.consoleStyle()) {
        if (std::abs(v) >= VALUE_MATE_IN_MAX_PLY) {
            std::string key = std::to_string(v);
            for (Move m : rootMoves[0].pv) key += ' ' + std::to_string(m.move());
            if (key == lastMateLine_) return;
            lastMateLine_ = key;
        }
        os << depth << "  " << formatScore(v) << "  " << std::fixed << std::setprecision(1)
           << static_cast<double>(mgr_.elapsed()) / 1000.0 << "s  " << mgr_.totalNodes() << ' ';
    } else {
        os << depth << ' ' << score << ' ' << mgr_.elapsed() / 10 << ' ' << mgr_.totalNodes();
    }
    Position p = pos_;
    for (Move m : rootMoves[0].pv) {
        os << ' ' << p.toSan(m);
        p.makeMove(m);
    }
    out::line(os.str());
}

// Detect Fortress (FR-172, SPEC EXT-74), after Guid and Bratko: in a won position the score grows
// with the depth, in a fortress it stands still. Only for analysis, and not where tablebases or
// bitbases already know the result.
constexpr int FORTRESS_ITERATIONS = 12;  // completed iterations that must agree
constexpr int FORTRESS_MIN_DEPTH = 20;
constexpr int FORTRESS_MIN_SCORE = 100;  // cp: smaller advantages are not called won
constexpr int FORTRESS_SPREAD = 10;      // cp between the lowest and the highest score
constexpr int FORTRESS_WITHDRAW = 20;    // cp: a later change of this size takes the hint back
// ME-315: the correction histories (FR-156) make the score of some fortresses creep on. A slow
// score also counts if the main lines get nowhere: the stronger side has pawns but hardly moves
// them or captures. Without pawns of its own, lines without progress say nothing.
constexpr int FORTRESS_LINE_ITERATIONS = 10;
constexpr int FORTRESS_LINE_SPREAD = 5;     // percent of the score
constexpr int FORTRESS_LINE_PROGRESS = 1;   // captures and pawn moves of the stronger side per line
constexpr int FORTRESS_LINE_WITHDRAW = 10;  // percent of the score, if that is more than FORTRESS_WITHDRAW

// Number of iterations at the end of the list with scores in a narrow band, 0 if there are too few.
static int fortressIterations(const std::vector<std::pair<int, int>>& scores) {
    auto agree = [&](int n, bool lines) {
        if (static_cast<int>(scores.size()) < n) return false;
        const auto first = scores.end() - n;
        const auto [low, high] = std::minmax_element(first, scores.end());
        const int lo = low->first, hi = high->first;
        const int least = std::min(std::abs(lo), std::abs(hi));
        if (least < FORTRESS_MIN_SCORE || (lo < 0) != (hi < 0)) return false;
        if (std::max(std::abs(lo), std::abs(hi)) >= VALUE_TB_WIN_IN_MAX_PLY) return false;
        if (!lines) return hi - lo <= FORTRESS_SPREAD;
        return hi - lo <= std::max(FORTRESS_SPREAD, least * FORTRESS_LINE_SPREAD / 100) &&
               std::all_of(first, scores.end(), [](const auto& s) { return s.second <= FORTRESS_LINE_PROGRESS; });
    };
    if (agree(FORTRESS_ITERATIONS, false)) return FORTRESS_ITERATIONS;
    return agree(FORTRESS_LINE_ITERATIONS, true) ? FORTRESS_LINE_ITERATIONS : 0;
}

bool Worker::fortressWanted() const {
    const SearchSettings& s = mgr_.settings;
    if (id_ != 0 || !s.detectFortress || mgr_.silent() || (mgr_.xboard() && !mgr_.consoleStyle())) return false;
    if (!mgr_.limits.infinite && !s.analyseMode) return false;
    if (mgr_.rootTbWdl() != SearchManager::NO_TB) return false;
    return !(s.useBitbases && pos_.pieceCount() <= bitbase::MAX_PIECES && bitbase::probe(pos_) != bitbase::PROBE_FAILED);
}

void Worker::checkFortress(int depth) {
    if (depth < fortressFrom_) return;
    int v = rootMoves[0].score;
    if (std::abs(v) < VALUE_TB_WIN_IN_MAX_PLY) v -= rootMoves[0].varietyBonus;
    const std::string prefix = mgr_.xboard() ? "" : "info string ";

    if (fortressHint_ != VALUE_NONE) {
        const int limit = std::max(FORTRESS_WITHDRAW, std::abs(fortressHint_) * FORTRESS_LINE_WITHDRAW / 100);
        if (std::abs(v - fortressHint_) <= limit) return;
        out::line(prefix + "possible fortress withdrawn: score changed at depth " + std::to_string(depth));
        fortressHint_ = VALUE_NONE;
        fortressScores_.clear();
    }
    // Captures and pawn moves of the stronger side in the main line
    int progress = 0;
    Position p = pos_;
    const Color stronger = v > 0 ? p.sideToMove() : ~p.sideToMove();
    for (const Move m : rootMoves[0].pv) {
        progress += p.sideToMove() == stronger && (p.isCapture(m) || p.pieceOn(m.from()).type() == PieceType::PAWN);
        p.makeMove(m);
    }
    if (!pos_.board().pieces(PieceType::PAWN, stronger)) progress = FORTRESS_LINE_PROGRESS + 1;
    fortressScores_.emplace_back(v, progress);
    if (fortressScores_.size() > FORTRESS_ITERATIONS) fortressScores_.erase(fortressScores_.begin());
    if (depth < FORTRESS_MIN_DEPTH) return;
    const int iterations = fortressIterations(fortressScores_);
    if (!iterations) return;
    fortressHint_ = v;
    out::line(prefix + "possible fortress: score almost unchanged from depth " +
              std::to_string(depth - iterations + 1) + " to " + std::to_string(depth) +
              ", the advantage may not be winnable");
}

// Avoid Repetitions (FR-180, SPEC EXT-89), after ShashChess. The search counts a position
// repeated within a line as a draw; with this option the winning side may not even return to an earlier setup
// of its own pieces while the opponent makes waiting moves.
constexpr int PROGRESS_SCORE = 150;   // cp: from here on a side counts as winning
constexpr int PROGRESS_GIVE_UP = 75;  // cp: below this the option is dropped for the rest of the search

void Worker::chooseProgressSide() {
    const SearchSettings& s = mgr_.settings;
    if (!s.avoidRepetitions || progressGivenUp_ || (!mgr_.limits.infinite && !s.analyseMode)) return;
    const int v = rootMoves[0].previousScore;
    if (v == -VALUE_INF) return;
    const int rootSide = rootColor_ == Color::WHITE ? 0 : 1;
    if (progressSide_ < 0) {
        if (std::abs(v) >= PROGRESS_SCORE) progressSide_ = v > 0 ? rootSide : rootSide ^ 1;
    } else if ((progressSide_ == rootSide ? v : -v) < PROGRESS_GIVE_UP) {
        // The win may need such a manoeuvre: search on normally.
        progressSide_ = -1;
        progressGivenUp_ = true;
    }
}

// True if the winning side has just moved a piece back so that all its pieces stand as earlier in
// this line, with only reversible moves in between. Leaving check that way is allowed.
bool Worker::returnsToEarlierSetup(int ply) {
    std::uint64_t h = 0;
    const Color side = progressSide_ == 0 ? Color::WHITE : Color::BLACK;
    for (const PieceType pt : {PieceType::PAWN, PieceType::KNIGHT, PieceType::BISHOP, PieceType::ROOK, PieceType::QUEEN, PieceType::KING}) {
        h = (h ^ pos_.board().pieces(pt, side).getBits()) * 0x9E3779B97F4A7C15ULL;
        h ^= h >> 32;
    }
    setupKey_[ply] = h;
    setupInCheck_[ply] = pos_.inCheck();
    if (ply < 3 || pos_.sideToMove() == side || setupInCheck_[ply - 1] || currentMove_[ply - 1] == Move::NULL_MOVE) return false;
    // The moves of one side change its setup every second ply: ply - 1 and ply - 2 differ anyway.
    for (int i = ply - 3; i >= std::max(0, ply - pos_.halfmoveClock()); --i)
        if (setupKey_[i] == h) return true;
    return false;
}

void Worker::iterativeDeepening(int maxIteration) {
    const bool mainThread = id_ == 0;
    const bool fortress = fortressWanted();
    // Up to the depth of an earlier search of this position the scores come from the hash table
    // and stand still in won positions as well, so only deeper iterations count.
    TTData known;
    if (fortress) {
        for (const int side : {-1, 0, 1})
            if ((side < 0 || mgr_.settings.avoidRepetitions) && tt_.probe(pos_.key() ^ progressKey(side), known))
                fortressFrom_ = std::max(fortressFrom_, known.depth + 1);
    }
    const int multiPV = std::min<int>(mgr_.settings.multiPV, static_cast<int>(rootMoves.size()));
    int lastReportedDepth = 0;
    Move lastReportedBest(Move::NO_MOVE);
    bool shown = false;  // a complete line was printed (not skipped by Minimal Reporting)

    for (rootDepth_ = 1; rootDepth_ < MAX_PLY; ++rootDepth_) {
        if (rootDepth_ > maxIteration) break;
        if (mgr_.limits.depth && rootDepth_ > mgr_.limits.depth) break;
        if (mgr_.settings.maxDepth && rootDepth_ > mgr_.settings.maxDepth) break;
        // Lazy SMP: helper threads skip some depths to diversify the search.
        if (!feature::HelpersAllDepths && !mainThread && rootDepth_ > 1 && (rootDepth_ + id_) % 4 == 0) continue;

        for (auto& rm : rootMoves) {
            rm.previousScore = rm.score;
            rm.nodes = 0;
        }
        const std::uint64_t iterationStart = nodes.load(std::memory_order_relaxed);
        chooseProgressSide();
        // ME-128 (Stockfish 11): contempt grows when SiCE stands better and shrinks when it stands
        // worse, from the score of the last iteration; not in analysis and not with White Contempt.
        dynContempt_ = 0;
        if (feature::DynamicContempt && !mgr_.settings.analyseMode && !mgr_.settings.whiteContempt && rootDepth_ > 4) {
            const int ps = rootMoves[0].previousScore;
            const int ct = mgr_.settings.contempt;
            if (ps != -VALUE_INF && std::abs(ps) < VALUE_TB_WIN_IN_MAX_PLY)
                dynContempt_ = (48 - ct / 2) * ps / (std::abs(ps) + 74);
        }

        for (pvIdx_ = 0; pvIdx_ < multiPV && !stopped(); ++pvIdx_) {
            seldepth = 0;
            int prev = rootMoves[pvIdx_].previousScore;
            int delta = tune::AspDelta + std::abs(prev) / tune::AspDivisor;
            int alpha = -VALUE_INF, beta = VALUE_INF;
            if (feature::AspirationWindows && mgr_.settings.searchSkill > 6 && rootDepth_ >= 5 && prev != -VALUE_INF && std::abs(prev) < VALUE_TB_WIN_IN_MAX_PLY) {
                alpha = std::max(prev - delta, -VALUE_INF);
                beta = std::min(prev + delta, VALUE_INF);
            }
            int failedHigh = 0;  // ME-129
            while (true) {
                const int depth = feature::RootFailHighReduction ? std::max(1, rootDepth_ - failedHigh) : rootDepth_;
                const int score = search<true>(alpha, beta, depth, 0, false);
                std::stable_sort(rootMoves.begin() + pvIdx_, rootMoves.end());
                if (stopped()) break;
                if (score <= alpha) {
                    if (mainThread && multiPV == 1) reportPv(rootDepth_, alpha, beta, pvIdx_);
                    beta = (alpha + beta) / 2;
                    alpha = std::max(score - delta, -VALUE_INF);
                    failedHigh = 0;
                } else if (score >= beta) {
                    if (mainThread && multiPV == 1) reportPv(rootDepth_, alpha, beta, pvIdx_);
                    beta = std::min(score + delta, VALUE_INF);
                    ++failedHigh;
                } else {
                    break;
                }
                delta += delta / 2;
                if (delta > 1000) alpha = -VALUE_INF, beta = VALUE_INF;
            }
            std::stable_sort(rootMoves.begin(), rootMoves.begin() + pvIdx_ + 1);
        }

        if (stopped()) break;
        completedDepth = rootDepth_;
        if (mainThread) {
            pvIdx_ = multiPV - 1;
            reportPv(rootDepth_, -VALUE_INF, VALUE_INF, -1);
            lastReportedDepth = rootDepth_;
            if (rootDepth_ >= mgr_.settings.minimalReporting) {
                lastReportedBest = rootMoves[0].move;
                shown = true;
            }
            if (fortress) checkFortress(rootDepth_);
            // FR-157: with several lines every line gets its own search, so the share says nothing.
            const std::uint64_t iterationNodes = nodes.load(std::memory_order_relaxed) - iterationStart;
            const double bestShare = multiPV == 1 && iterationNodes > 0
                                         ? static_cast<double>(rootMoves[0].nodes) / static_cast<double>(iterationNodes)
                                         : -1.0;
            if (mgr_.shouldStopAfterIteration(rootDepth_, rootMoves[0].move, rootMoves[0].score, bestShare)) break;
        }
    }

    // If an interrupted iteration produced a new best move, report its line so that the
    // last pv starts with the bestmove (SPEC UCI-12). With Minimal Reporting (FR-104) the
    // last completed line is printed here if all lines were below the limit.
    if (mainThread && (rootMoves[0].move != lastReportedBest || !shown) && rootMoves[0].score != -VALUE_INF) {
        pvIdx_ = 0;
        reportPv(std::max(lastReportedDepth, 1), -VALUE_INF, VALUE_INF, 0, true);
    }
}

// Mate search for "go mate n" (FR-165, SPEC EXT-83). A short alpha-beta search first gives a move
// for the case that there is no mate or that time runs out; the answer about the mate comes from
// the proof-number search in matesolver.cpp alone.
void Worker::mateSearch() {
    constexpr int FIRST_DEPTH = 8;
    constexpr std::uint64_t FIRST_BUDGET = 200000;  // nodes
    constexpr std::size_t MIN_TABLE_MB = 64;

    iterativeDeepening(FIRST_DEPTH);
    rootDepth_ = std::max(rootDepth_, 2);  // from now on stop and the limits end the search at once

    const auto& lim = mgr_.limits;
    int limit = std::min(2 * std::min(lim.mate, MAX_PLY / 2) - 1, MAX_PLY - 1);
    if (lim.depth) limit = std::min(limit, lim.depth);
    if (limit % 2 == 0) --limit;  // a mate takes an odd number of plies

    const bool text = !mgr_.silent() && !mgr_.xboard();
    int plies = 1;  // all shorter mates are excluded
    TimePoint lastReport = mgr_.elapsed();
    auto tick = [&] {
        addNode();
        checkTime();
        if (text && mgr_.settings.printPv && (nodes.load(std::memory_order_relaxed) & 1023) == 0) {
            const TimePoint ms = mgr_.elapsed();
            if (ms - lastReport >= 1000) {
                lastReport = ms;
                const std::uint64_t n = mgr_.totalNodes();
                out::line("info depth " + std::to_string(plies) + " nodes " + std::to_string(n) + " nps " +
                          std::to_string(n * 1000 / static_cast<std::uint64_t>(ms)) + " time " + std::to_string(ms));
            }
        }
        return stopped();
    };
    std::vector<Move> moves;
    for (const auto& rm : rootMoves) moves.push_back(rm.move);
    MateSolver solver(pos_, moves, mgr_.settings.fiftyPlies, std::max(MIN_TABLE_MB, tt_.sizeMb()), tick);

    // The limit grows move by move, so the first mate is the shortest. Where that takes long, the
    // full limit gets the same effort in turn: long forced mates are often found there at once.
    const std::size_t lines = std::min<std::size_t>(static_cast<std::size_t>(std::max(1, mgr_.settings.multiPV)), rootMoves.size());
    std::size_t found = 0;
    bool shortest = true, none = false;
    std::uint64_t budget = FIRST_BUDGET;
    while (found < lines && !none && !stopped()) {
        MateSolver::Result r = solver.solve(plies, budget);
        bool atLimit = plies == limit;
        if (r.status == MateSolver::Status::NoMate && !atLimit) {
            plies += 2;
            continue;
        }
        if (r.status == MateSolver::Status::Unknown) {
            if (!atLimit && !solver.aborted()) {
                r = solver.solve(limit, budget);
                if (r.status == MateSolver::Status::Mate && r.plies > plies) shortest = false;
            }
            budget *= 2;
        }
        if (r.status == MateSolver::Status::NoMate) none = true;
        if (r.status != MateSolver::Status::Mate) continue;

        const auto it = std::find_if(rootMoves.begin(), rootMoves.end(), [&](const RootMove& rm) { return rm.move == r.pv[0]; });
        it->score = it->previousScore = VALUE_MATE - r.plies;
        it->pv = r.pv;
        it->seldepth = r.plies;
        std::rotate(rootMoves.begin() + static_cast<std::ptrdiff_t>(found), it, it + 1);
        if (found == 0) completedDepth = r.plies;
        ++found;
        solver.exclude(r.pv[0]);
        budget = FIRST_BUDGET;
    }

    if (text && found == 0) {
        if (none) out::line("info string no mate in " + std::to_string((limit + 1) / 2));
        else out::line("info string mate search stopped" + (plies > 1 ? ", no mate in " + std::to_string((plies - 1) / 2) : std::string()));
    } else if (text && !shortest) {
        out::line("info string a shorter mate is not excluded" + (plies > 1 ? ", no mate in " + std::to_string((plies - 1) / 2) : std::string()));
    }
    pvIdx_ = static_cast<int>(lines) - 1;
    reportPv(std::max(completedDepth, 1), -VALUE_INF, VALUE_INF, -1, true);
}

template <bool PV>
int Worker::search(int alpha, int beta, int depth, int ply, bool cutNode) {
    const bool root = ply == 0;
    pvLen_[ply] = ply;  // also in non-PV nodes, so a cutoff never copies a stale line
    if (depth <= 0) return qsearch<PV>(alpha, beta, ply, 0);

    addNode();
    checkTime();
    if (PV && ply > seldepth) seldepth = ply;

    const bool inCheck = pos_.inCheck();
    const bool noProgress = progressSide_ >= 0 && returnsToEarlierSetup(ply);
    if (!root) {
        if (stopped()) return 0;
        if (ply >= MAX_PLY) return inCheck ? 0 : evaluateNode();
        if (pos_.isSearchRepetition(ply) || (noProgress && !(inCheck && !pos_.hasLegalMove()))) return drawValue();
        if (pos_.isInsufficientMaterial()) return drawValue();
        if (pos_.halfmoveClock() >= mgr_.settings.fiftyPlies)
            return (inCheck && !pos_.hasLegalMove()) ? matedIn(ply) : drawValue();
        // Upcoming repetition (FR-16): the side to move can force a draw by repetition, so the
        // node is worth at least the draw score.
        if (feature::UpcomingRepetition) {
            const int dv = drawValue();
            if (alpha < dv && pos_.hasUpcomingRepetition(ply)) {
                alpha = dv;
                if (alpha >= beta) return alpha;
            }
        }
        if (feature::MateDistancePruning) {
            alpha = std::max(matedIn(ply), alpha);
            beta = std::min(mateIn(ply + 1), beta);
            if (alpha >= beta) return alpha;
        }
    }

    const Key key = ttKey();
    // FR-10: in the singular extension search one move is left out; that search neither reads
    // nor writes the TT entry of the position, whose values belong to the full move list.
    const Move excluded = excludedMove_[ply];
    const bool excludedSearch = excluded != Move::NO_MOVE;
    TTData tte;
    const bool ttHit = !excludedSearch && tt_.probe(key, tte);
    // ttPv (FR-93): the position is or was on a principal variation.
    const bool ttPv = PV || (feature::TtPv && ttHit && tte.pv);
    const int ttScore = (ttHit && tte.bound != BOUND_NONE) ? scoreFromTT(tte.score, ply) : VALUE_NONE;
    Move ttMove = root ? rootMoves[pvIdx_].move : (ttHit ? tte.move : Move(Move::NO_MOVE));
    if (!root && ttMove != Move::NO_MOVE && !pos_.isLegal(ttMove)) ttMove = Move(Move::NO_MOVE);

    // SearchSkill gates the search techniques in Rodent IV's order (STR-06): > 0 TT cutoffs,
    // > 1 null move, > 2 LMR, > 3 razoring, > 4 futility and SEE pruning, > 5 late move pruning,
    // > 6 aspiration windows, > 7 reverse futility pruning (9 and 10 are equal in SiCE).
    const int skill = mgr_.settings.searchSkill;
    const bool tacticalMode = tactical_;  // Tactical Mode (FR-95), Tactical Threads (FR-178): less pruning
    if (!PV && skill > 0 && ttHit && tte.depth >= depth && pos_.halfmoveClock() < 90 &&
        ((tte.bound == BOUND_LOWER && ttScore >= beta) || (tte.bound == BOUND_UPPER && ttScore <= alpha) ||
         tte.bound == BOUND_EXACT)) {
        if (feature::TtCutoffHistory && ttScore >= beta && ttMove != Move::NO_MOVE && !pos_.isTactical(ttMove))
            rewardQuiet(ttMove, ply, historyBonus(depth));
        return ttScore;
    }

    // Syzygy WDL in the search (TB-02, SRC-08): only after a capture or pawn move (Fathom needs
    // a 50-move counter of 0) and without castling rights. Where no Syzygy table answers, a
    // draw in the built-in bitbases (FR-105, up to 4 pieces) ends the node as well; their wins
    // and losses go into the evaluation (evaluateNode), so that the search still makes progress.
    if (!root && !excludedSearch && mgr_.settings.useBitbases && !mgr_.swindleActive() &&
        pos_.pieceCount() <= bitbase::MAX_PIECES &&
        !(mgr_.settings.useSyzygy && tb::probeable(pos_, mgr_.settings.tbProbeLimit)) && bitbase::probe(pos_) == 0) {
        tbHits.fetch_add(1, std::memory_order_relaxed);
        return drawValue();
    }
    // FR-53: SyzygyProbeLimit caps the piece count; with as many pieces as the largest usable
    // table the probe needs at least SyzygyProbeDepth, smaller endgames are always probed.
    // Without Syzygy50MoveRule, cursed wins and blessed losses count as wins and losses.
    const int tbCardinality = std::min(tb::largest(), mgr_.settings.tbProbeLimit);
    if (!root && !excludedSearch && mgr_.settings.useSyzygy && !mgr_.swindleActive() && pos_.halfmoveClock() == 0 &&
        tb::probeable(pos_, tbCardinality) &&
        (pos_.pieceCount() < tbCardinality || depth >= mgr_.settings.tbProbeDepth)) {
        int wdl = tb::probeWdl(pos_);
        if (!mgr_.settings.tbRule50 && wdl != tb::PROBE_FAILED) wdl = wdl > 0 ? 2 : wdl < 0 ? -2 : 0;
        if (wdl != tb::PROBE_FAILED) {
            tbHits.fetch_add(1, std::memory_order_relaxed);
            const int v = wdl >= 2 ? VALUE_TB_WIN - ply : wdl <= -2 ? -VALUE_TB_WIN + ply : wdl == 0 ? drawValue() : wdl;
            const Bound b = wdl >= 2 ? BOUND_LOWER : wdl <= -2 ? BOUND_UPPER : BOUND_EXACT;
            if (b == BOUND_EXACT || (b == BOUND_LOWER && v >= beta) || (b == BOUND_UPPER && v <= alpha)) {
                tt_.store(key, Move(Move::NO_MOVE), scoreToTT(v, ply), VALUE_NONE, std::min(MAX_PLY - 1, depth + 6), b, ttPv);
                return v;
            }
        }
    }

    int eval, rawEval;  // rawEval goes into the TT, eval adds the correction history (FR-15)
    if (inCheck) {
        eval = rawEval = VALUE_NONE;
    } else {
        rawEval = (ttHit && tte.eval != VALUE_NONE && std::abs(tte.eval) < VALUE_TB_WIN_IN_MAX_PLY) ? tte.eval : nodeEval(ply);
        if (!ttHit && !excludedSearch) tt_.store(key, Move(Move::NO_MOVE), VALUE_NONE, rawEval, -1, BOUND_NONE, ttPv);
        eval = correctedEval(rawEval, ply);
    }
    staticEval_[ply] = eval;
    const bool improving = !inCheck && ply >= 2 && (staticEval_[ply - 2] == VALUE_NONE || eval > staticEval_[ply - 2]);
    killers_.moves[ply + 1][0] = killers_.moves[ply + 1][1] = Move(Move::NO_MOVE);

    // Hindsight (FR-158, as in Stockfish 17): the move to this node was searched with a reduction,
    // and now its evaluation is known. gain is what the side to move has won by that move (the two
    // evaluations are from opposite sides). No gain: the move is better than its large reduction
    // assumed, so the node gets a ply back. A clear gain: the move is bad, one ply less is enough.
    if (feature::HindsightDepth && !root && !inCheck && !excludedSearch && reduction_[ply - 1] > 0 &&
        staticEval_[ply - 1] != VALUE_NONE) {
        const int gain = eval + staticEval_[ply - 1];
        if (reduction_[ply - 1] >= HINDSIGHT_REDUCTION && gain <= 0) ++depth;
        else if (depth >= 2 && gain > HINDSIGHT_MARGIN) --depth;
    }

    // Internal iterative reduction (FR-12, as in Weiss): without a TT move the move ordering is
    // poor and the node is probably new, so it is searched one ply shallower.
    if (feature::InternalIterativeReduction && !root && !excludedSearch && depth >= 4 && ttMove == Move::NO_MOVE)
        --depth;

    // Use the TT score as a better estimate of the position value where its bound allows it.
    int estimate = eval;
    if (!inCheck && ttHit && ttScore != VALUE_NONE && std::abs(ttScore) < VALUE_TB_WIN_IN_MAX_PLY &&
        ((tte.bound == BOUND_LOWER && ttScore > eval) || (tte.bound == BOUND_UPPER && ttScore < eval)))
        estimate = ttScore;

    if (!PV && !inCheck) {
        // Razoring
        if (feature::Razoring && !tacticalMode && skill > 3 && depth <= 3 && std::abs(alpha) < VALUE_TB_WIN_IN_MAX_PLY &&
            estimate + tune::RazorBase + tune::RazorDepth * depth <= alpha) {
            const int v = qsearch<false>(alpha, alpha + 1, ply, 0);
            if (v <= alpha) return v;
        }
        // Reverse futility pruning (FR-04)
        if (feature::ReverseFutility && !tacticalMode && skill > 7 && depth <= tune::RfpMaxDepth && std::abs(beta) < VALUE_TB_WIN_IN_MAX_PLY &&
            estimate - tune::RfpMargin * (depth - (improving ? 1 : 0)) >= beta)
            return estimate;
        // Null move pruning
        // While a verification search runs (FR-90), null moves of the verifying side are not
        // tried again in the first plies of that search.
        if (feature::NullMove && mgr_.settings.useNullMove && skill > 1 && !excludedSearch && depth >= 3 && estimate >= beta && eval >= beta && pos_.hasNonPawnMaterial(pos_.sideToMove()) &&
            currentMove_[ply - 1] != Move::NULL_MOVE && beta > -VALUE_TB_WIN_IN_MAX_PLY &&
            (ply >= nmpMinPly_ || pos_.sideToMove() != nmpColor_)) {
            const int R = tune::NmpBase + depth / tune::NmpDepthDiv + std::min(3, (estimate - beta) / tune::NmpEvalDiv);
            setContRow(ply, Move(Move::NULL_MOVE));
            capturedAt_[ply] = false;
            // ME-174 (Ethereal): the position after the null move differs only in the side to
            // move, so its evaluation is the parent's negated plus twice the tempo bonus. Not where
            // the evaluation depends on more than the board (eval blur, bitbases, 50-move damping).
            nullEval_[ply + 1] = VALUE_NONE;
            if (feature::NullMoveEval && !feature::FiftyMoveDamping && mgr_.settings.evalBlur == 0 &&
                !(mgr_.settings.useBitbases && pos_.pieceCount() <= bitbase::MAX_PIECES))
                nullEval_[ply + 1] = std::clamp(-rawEval + 2 * tempoBonus(pos_), -VALUE_TB_WIN_IN_MAX_PLY + 1, VALUE_TB_WIN_IN_MAX_PLY - 1);
            doubleExt_[ply + 1] = doubleExt_[ply];
            pos_.makeNullMove();
            currentMove_[ply] = Move(Move::NULL_MOVE);
            int v = -search<false>(-beta, -beta + 1, depth - R, ply + 1, !cutNode);
            pos_.unmakeNullMove();
            if (stopped()) return 0;
            if (v >= beta) {
                if (v >= VALUE_TB_WIN_IN_MAX_PLY) v = beta;
                // Null move verification (FR-90, as in Stockfish 11): at high depth the cutoff
                // is confirmed by a reduced search without null moves for this side, which
                // protects against wrong cutoffs in zugzwang positions.
                if (!feature::NullMoveVerification || nmpMinPly_ || depth < tune::NmpVerifyDepth) return v;
                nmpMinPly_ = ply + 3 * (depth - R) / 4;
                nmpColor_ = pos_.sideToMove();
                const int verify = search<false>(beta - 1, beta, depth - R, ply, false);
                nmpMinPly_ = 0;
                if (stopped()) return 0;
                if (verify >= beta) return v;
            }
        }

        // ProbCut (FR-11, as in Stockfish 11): a good capture whose reduced search clearly
        // beats beta (by ProbCutMargin) is taken as proof that the node fails high. Each
        // candidate is first checked by quiescence, then by a search 4 plies shallower.
        if (feature::ProbCut && !tacticalMode && skill > 7 && !excludedSearch && depth >= 5 &&
            std::abs(beta) < VALUE_TB_WIN_IN_MAX_PLY) {
            const int rBeta = std::min(beta + tune::ProbCutMargin - tune::ProbCutImproving * (improving ? 1 : 0),
                                       VALUE_TB_WIN_IN_MAX_PLY - 1);
            // Skip it when the TT already says from a similar depth that the node stays below rBeta.
            if (!(ttHit && tte.depth >= depth - 3 && ttScore != VALUE_NONE && ttScore < rBeta)) {
                MovePicker pc(pos_, ttMove, false);
                int tried = 0;
                for (Move m; (m = pc.next()) != Move::NO_MOVE && tried < 2 + 2 * (cutNode ? 1 : 0);) {
                    if (!pos_.isTactical(m) || !pos_.seeGe(m, rBeta - eval)) continue;
                    ++tried;
                    setContRow(ply, m);
                    capturedAt_[ply] = pos_.isCapture(m) && m.typeOf() != Move::CASTLING;
                    doubleExt_[ply + 1] = doubleExt_[ply];
                    pos_.makeMove(m);
                    currentMove_[ply] = m;
                    int v = -qsearch<false>(-rBeta, -rBeta + 1, ply + 1, 0);
                    if (v >= rBeta) v = -search<false>(-rBeta, -rBeta + 1, depth - 4, ply + 1, !cutNode);
                    pos_.unmakeMove(m);
                    if (stopped()) return 0;
                    if (v >= rBeta) {
                        tt_.store(key, m, scoreToTT(v, ply), rawEval, depth - 3, BOUND_LOWER, ttPv);
                        return v;
                    }
                }
            }
        }
    }

    const BreadcrumbHolder breadcrumb(feature::Breadcrumbs ? mgr_.breadcrumb(key, ply) : nullptr, this, key);  // FR-148

    const Color us = pos_.sideToMove();
    const int histLimit = -HistoryTable::HistoryMax + HistoryTable::HistoryMax * std::max(10, mgr_.settings.selectivity) / 100;
    int bestScore = -VALUE_INF;
    Move bestMove(Move::NO_MOVE);
    int moveCount = 0;
    Move quietsTried[64];
    int quietCount = 0;
    Move capturesTried[32];
    int captureCount = 0;
    const int origAlpha = alpha;

    // Previous move of the opponent (for the counter move) and the continuation rows (FR-09).
    const Move prevMove = ply > 0 ? currentMove_[ply - 1] : Move(Move::NO_MOVE);
    const int prevPiece = movedPiece_[ply + 1];
    const bool prevReal = prevMove != Move::NO_MOVE && prevMove != Move::NULL_MOVE && prevPiece < 12;
    ContinuationHistory::Row* const emptyRow = contHist_->row(12, 0);
    ContinuationHistory::Row* const cont1 = feature::ContinuationHistory ? contRow_[ply + 1] : emptyRow;
    ContinuationHistory::Row* const cont2 = feature::ContinuationHistory ? contRow_[ply] : emptyRow;
    ContinuationHistory::Row* const cont4 =
        feature::ContinuationHistory && feature::ContHist4 && ply >= 2 ? contRow_[ply - 2] : emptyRow;
    OrderingTables tables;
    tables.killers = &killers_;
    tables.history = &history_;
    tables.cont1 = cont1;
    tables.cont2 = cont2;
    if (cont4 != emptyRow) tables.cont4 = cont4;
    if (feature::LowPlyHistory && ply < LowPlyHistoryTable::PLIES) tables.lowPly = &lowPlyHistory_;
    tables.captures = feature::CaptureHistory ? &captureHistory_ : nullptr;
    if (feature::CounterMoves && prevReal) tables.counterMove = counterMoves_.moves[prevPiece][prevMove.to().index()];
    MovePicker mp(pos_, ttMove, ply, tables);
    const bool ttCapture = ttMove != Move::NO_MOVE && pos_.isTactical(ttMove);
    std::size_t rootIdx = static_cast<std::size_t>(pvIdx_);

    while (true) {
        Move m;
        if (root) {
            if (rootIdx >= rootMoves.size()) break;
            m = rootMoves[rootIdx++].move;
        } else {
            m = mp.next();
            if (m == Move::NO_MOVE) break;
            if (m == excluded) continue;
        }
        ++moveCount;

        const bool tactical = pos_.isTactical(m);
        const bool quiet = !tactical;
        const bool givesCheck = pos_.givesCheck(m);
        const bool seeGood = !feature::CaptureLmr || !tactical || pos_.seeGe(m, 0);

        if (root && id_ == 0 && !mgr_.silent() && !mgr_.xboard() && mgr_.settings.printPv && mgr_.elapsed() > 1000 &&
            rootDepth_ >= mgr_.settings.minimalReporting) {
            out::line("info depth " + std::to_string(rootDepth_) + " currmove " + pos_.toUciOut(m) + " currmovenumber " +
                      std::to_string(moveCount + pvIdx_));
        }

        // Shallow depth pruning
        // Selectivity (Rodent "hist_perc"): quiet moves with a history score at or above
        // histLimit are neither pruned nor reduced.
        const int histScore = quiet ? history_.get(us, m) : 0;
        int statScore = histScore;  // history plus continuation history (FR-09), for LMR
        if (quiet) {
            const int pc = static_cast<int>(pos_.pieceOn(m.from()).internal());
            statScore += (*cont1)[pc][m.to().index()] + (*cont2)[pc][m.to().index()];
            if (cont4 != emptyRow) statScore += (*cont4)[pc][m.to().index()];
        }
        const bool prunable = histScore < histLimit;
        if (!root && bestScore > -VALUE_TB_WIN_IN_MAX_PLY) {
            if (quiet && !givesCheck && prunable) {
                if (feature::LateMovePruning && !tacticalMode && skill > 5 && !inCheck && depth <= tune::LmpMaxDepth &&
                    moveCount > (tune::LmpBase + depth * depth) / (improving ? 1 : 2))
                    continue;
                if (feature::Futility && !tacticalMode && skill > 4 && !inCheck && depth <= tune::FutilityMaxDepth &&
                    eval + tune::FutilityBase + tune::FutilityDepth * depth <= alpha)
                    continue;
                if (feature::HistoryPruning && !tacticalMode && skill > 5 && !inCheck && depth <= 3 && statScore < -4000 * depth) continue;
                // ME-175 (Ethereal 12.75): counter move and follow-up move pruning on the
                // continuation history of the opponent's last move and of our own move before it.
                if (feature::CounterMovePruning && feature::ContinuationHistory && !tacticalMode && skill > 5 && !PV &&
                    !inCheck && depth <= (improving ? 2 : 3)) {
                    const int pc = static_cast<int>(pos_.pieceOn(m.from()).internal());
                    if ((*cont1)[pc][m.to().index()] < (improving ? -1000 : 0)) continue;
                    if ((*cont2)[pc][m.to().index()] < (improving ? -4000 : -2000)) continue;
                }
                if (feature::SeePruning && skill > 4 && depth <= 8 && !pos_.seeGe(m, -tune::SeeQuietMargin * depth)) continue;
            } else if (feature::SeePruning && skill > 4 && (!quiet || givesCheck) && depth <= 6 && !pos_.seeGe(m, -tune::SeeNoisyMargin * depth)) {
                continue;
            }
        }

        // Extensions, at most one ply per move and limited to keep the tree finite:
        // check (FR-08); castling, advanced passed pawn push of the first killer and the last
        // capture of a piece before a pawn ending or a light endgame (FR-91, as in Stockfish 11).
        int extension = 0;
        if (ply < (tacticalMode ? 3 : 2) * rootDepth_) {
            // Singular extension (FR-10, as in Stockfish 11): if every other move stays clearly
            // below the TT score of the TT move, the TT move is extended. If even the other
            // moves reach beta, the node is cut (multi-cut).
            if (feature::SingularExtension && !root && !excludedSearch && skill > 7 && depth >= 8 && m == ttMove &&
                (tte.bound == BOUND_LOWER || tte.bound == BOUND_EXACT) && tte.depth >= depth - 3 &&
                std::abs(ttScore) < VALUE_TB_WIN_IN_MAX_PLY) {
                const int sBeta = ttScore - 2 * depth;
                excludedMove_[ply] = m;
                const int sv = search<false>(sBeta - 1, sBeta, depth / 2, ply, cutNode);
                excludedMove_[ply] = Move(Move::NO_MOVE);
                if (stopped()) return 0;
                if (sv < sBeta) {
                    extension = 1;
                    // ME-130 (Berserk 4.5.1): a TT move far above all others is extended twice,
                    // at most 6 times on one path.
                    if (feature::DoubleExtension && !PV && sv < sBeta - 50 && doubleExt_[ply] < 6) extension = 2;
                } else if (sBeta >= beta) return sBeta;
            }
            // ME-130 (Berserk 4.5.1): a quiet TT move with a very high history.
            if (extension == 0 && feature::HistoryExtension && !root && depth >= 8 && m == ttMove && quiet &&
                histScore >= 12000)
                extension = 1;
            // ME-130: recapture on the square of the previous capture in a PV node.
            if (extension == 0 && feature::RecaptureExtension && PV && !root && pos_.isCapture(m) &&
                m.typeOf() != Move::CASTLING && capturedAt_[ply - 1] && currentMove_[ply - 1] != Move::NULL_MOVE &&
                m.to() == currentMove_[ply - 1].to())
                extension = 1;
            // The others never lower a double extension (EXT-60).
            if (extension == 0) {
                if (feature::CheckExtension && givesCheck &&
                    (!feature::CheckExtensionSeeSafe || pos_.seeGe(m, 0))) {
                    extension = 1;
                } else if (feature::CastlingExtension && m.typeOf() == Move::CASTLING) {
                    extension = 1;
                } else if (feature::PassedPawnExtension && m == killers_.moves[ply][0] &&
                           pos_.movedPiece(m) == PieceType::PAWN &&
                           (us == Color::WHITE ? static_cast<int>(m.to().rank()) >= 5 : static_cast<int>(m.to().rank()) <= 2) &&
                           pawnPassedAt(pos_, us, m.to())) {
                    extension = 1;
                } else if (feature::LastCaptureExtension && pos_.isCapture(m) && m.typeOf() != Move::CASTLING) {
                    const PieceType cap = pos_.capturedPiece(m);
                    if (cap != PieceType::PAWN && cap != PieceType::NONE &&
                        nonPawnMaterial(pos_) - SeeValue[static_cast<int>(cap)] <= 2 * SeeValue[3])
                        extension = 1;
                }
            }
        }
        const int newDepth = depth - 1 + extension;

        // Variety (FR-102): at the root the move is searched against the window lowered by its
        // bonus (wa, wb), so that bounds stay exact after the bonus is added back.
        int vb = 0;
        if (root && mgr_.settings.variety > 0) {
            const auto it = std::find_if(rootMoves.begin(), rootMoves.end(), [&](const RootMove& r) { return r.move == m; });
            if (it != rootMoves.end()) vb = it->varietyBonus;
        }
        const int wa = std::max(alpha - vb, -VALUE_INF), wb = std::max(beta - vb, -VALUE_INF + 1);

        setContRow(ply, m);
        capturedAt_[ply] = pos_.isCapture(m) && m.typeOf() != Move::CASTLING;
        doubleExt_[ply + 1] = doubleExt_[ply] + (extension >= 2 ? 1 : 0);
        pos_.makeMove(m);
        currentMove_[ply] = m;
        tt_.prefetch(ttKey());
        const std::uint64_t nodesBefore = root ? nodes.load(std::memory_order_relaxed) : 0;

        int v = -VALUE_INF;
        if (feature::LMR && mgr_.settings.useLmr && skill > 2 && prunable && depth >= 3 && moveCount > 1 + (PV ? 1 : 0) && quiet) {
            int r = reductions_[std::min(depth, 63)][std::min(moveCount, 63)];
            if (PV) r -= 1;
            if (tacticalMode) r -= 1;
            else if (ttPv) r -= 1;  // FR-93
            if (!improving) r += 1;
            if (cutNode) r += 1;
            if (breadcrumb.marked()) r += 1;  // FR-148
            if (inCheck || givesCheck) r -= 1;
            if (m == killers_.moves[ply][0] || m == killers_.moves[ply][1]) r -= 1;
            if (feature::TtCaptureReduction && ttCapture) r += 1;
            r -= statScore / (2 * tune::LmrHistoryDiv);
            r = std::clamp(r, 0, std::max(0, newDepth - 1));
            reduction_[ply] = r;
            v = -search<false>(-wa - 1, -wa, newDepth - r, ply + 1, true);
            reduction_[ply] = 0;
            if (v > wa && r > 0) v = -search<false>(-wa - 1, -wa, newDepth, ply + 1, !cutNode);
        } else if (feature::CaptureLmr && mgr_.settings.useLmr && skill > 2 && !tacticalMode && depth >= 3 &&
                   moveCount > 1 + (PV ? 1 : 0) && tactical && !givesCheck && !inCheck && !seeGood) {
            // Captures that lose material in the exchange are reduced like quiet moves, but less.
            int r = reductions_[std::min(depth, 63)][std::min(moveCount, 63)] / 2 + (cutNode ? 1 : 0) - (PV ? 1 : 0);
            r = std::clamp(r, 1, std::max(1, newDepth - 1));
            v = -search<false>(-wa - 1, -wa, newDepth - r, ply + 1, true);
            if (v > wa) v = -search<false>(-wa - 1, -wa, newDepth, ply + 1, !cutNode);
        } else if (!PV || moveCount > 1) {
            v = -search<false>(-wa - 1, -wa, newDepth, ply + 1, !cutNode);
        }
        if (PV && (moveCount == 1 || (v > wa && (root || v < wb))))
            v = -search<true>(-wb, -wa, newDepth, ply + 1, false);

        pos_.unmakeMove(m);
        if (stopped()) return 0;

        // FR-102: the move was searched against a window lowered by its bonus; add it back.
        if (vb != 0 && std::abs(v) < VALUE_TB_WIN_IN_MAX_PLY) v += vb;

        if (root) {
            RootMove& rm = *std::find_if(rootMoves.begin(), rootMoves.end(), [&](const RootMove& r) { return r.move == m; });
            rm.nodes += nodes.load(std::memory_order_relaxed) - nodesBefore;
            if (moveCount == 1 || v > alpha) {
                if (feature::SharedInstability && moveCount > 1 && pvIdx_ == 0)
                    bestMoveChanges.fetch_add(1, std::memory_order_relaxed);
                rm.score = v;
                rm.seldepth = seldepth;
                rm.pv.assign(1, m);
                for (int i = 1; i < pvLen_[1]; ++i) rm.pv.push_back(pv_[1][i]);
            } else {
                rm.score = -VALUE_INF;
            }
        }

        if (v > bestScore) {
            bestScore = v;
            if (v > alpha) {
                bestMove = m;
                if (PV) updatePv(ply, m);
                if (v >= beta) break;
                alpha = v;
            }
        }
        if (m != bestMove) {
            if (quiet && quietCount < 64) quietsTried[quietCount++] = m;
            else if (!quiet && captureCount < 32) capturesTried[captureCount++] = m;
        }
    }

    if (moveCount == 0) return excludedSearch ? alpha : inCheck ? matedIn(ply) : drawValue();

    // History heuristic and killer moves (FR-01), continuation history and counter move
    // (FR-09), capture history (FR-13)
    if (bestMove != Move::NO_MOVE && bestScore >= beta) {
        const int bonus = historyBonus(depth);
        auto contUpdate = [&](Move m, int b) {
            const int pc = static_cast<int>(pos_.pieceOn(m.from()).internal());
            if (cont1 != emptyRow) gravityUpdate((*cont1)[pc][m.to().index()], b);
            if (cont2 != emptyRow) gravityUpdate((*cont2)[pc][m.to().index()], b);
            if (cont4 != emptyRow && !inCheck) gravityUpdate((*cont4)[pc][m.to().index()], b);  // SF11: not in check
        };
        if (!pos_.isTactical(bestMove)) {
            killers_.update(ply, bestMove);
            history_.update(us, bestMove, bonus);
            contUpdate(bestMove, bonus);
            if (feature::LowPlyHistory) lowPlyHistory_.update(ply, bestMove, bonus);
            if (prevReal) counterMoves_.moves[prevPiece][prevMove.to().index()] = bestMove;
            for (int i = 0; i < quietCount; ++i) {
                history_.update(us, quietsTried[i], -bonus);
                contUpdate(quietsTried[i], -bonus);
                if (feature::LowPlyHistory) lowPlyHistory_.update(ply, quietsTried[i], -bonus);
            }
        } else if (feature::CaptureHistory) {
            gravityUpdate(captureHistory_.at(pos_, bestMove), bonus);
        }
        if (feature::CaptureHistory)
            for (int i = 0; i < captureCount; ++i) gravityUpdate(captureHistory_.at(pos_, capturesTried[i]), -bonus);
    }

    if (!root) bestScore = blendFailHigh(bestScore, beta, depth);

    // Correction history (FR-15): only where the result says something about the static
    // evaluation (a fail high above it or a fail low below it, a quiet or no best move).
    if (feature::CorrectionHistory && !inCheck && !excludedSearch && !stopped() &&
        (bestMove == Move::NO_MOVE || !pos_.isTactical(bestMove)) && std::abs(bestScore) < VALUE_TB_WIN_IN_MAX_PLY &&
        !(bestScore >= beta && bestScore <= eval) && !(bestScore <= origAlpha && bestScore >= eval))
        updateCorrection(rawEval, bestScore, depth, ply);

    if (!(root && pvIdx_ > 0) && !excludedSearch) {
        const Bound bound = bestScore >= beta ? BOUND_LOWER : (PV && bestScore > origAlpha ? BOUND_EXACT : BOUND_UPPER);
        tt_.store(key, bestMove, scoreToTT(bestScore, ply), rawEval, depth, bound, ttPv);
    }
    return bestScore;
}

template <bool PV>
int Worker::qsearch(int alpha, int beta, int ply, int qply) {
    pvLen_[ply] = ply;  // also in non-PV nodes, so a cutoff never copies a stale line
    addNode();
    checkTime();
    if (stopped()) return 0;
    if (PV && ply > seldepth) seldepth = ply;

    const bool inCheck = pos_.inCheck();
    if (ply >= MAX_PLY) return inCheck ? 0 : evaluateNode();
    const bool noProgress = progressSide_ >= 0 && returnsToEarlierSetup(ply);
    if (pos_.isSearchRepetition(ply) || (noProgress && !(inCheck && !pos_.hasLegalMove()))) return drawValue();
    if (pos_.isInsufficientMaterial()) return drawValue();
    if (pos_.halfmoveClock() >= mgr_.settings.fiftyPlies) return (inCheck && !pos_.hasLegalMove()) ? matedIn(ply) : drawValue();
    if (feature::UpcomingRepetition) {
        const int dv = drawValue();
        if (alpha < dv && pos_.hasUpcomingRepetition(ply)) {
            alpha = dv;
            if (alpha >= beta) return alpha;
        }
    }

    const Key key = ttKey();
    TTData tte;
    const bool ttHit = tt_.probe(key, tte);
    const bool ttPv = PV || (feature::TtPv && ttHit && tte.pv);
    const int ttScore = (ttHit && tte.bound != BOUND_NONE) ? scoreFromTT(tte.score, ply) : VALUE_NONE;
    if (!PV && ttHit && ttScore != VALUE_NONE && tte.bound != BOUND_NONE &&
        ((tte.bound == BOUND_LOWER && ttScore >= beta) || (tte.bound == BOUND_UPPER && ttScore <= alpha) ||
         tte.bound == BOUND_EXACT))
        return ttScore;
    Move ttMove = ttHit ? tte.move : Move(Move::NO_MOVE);
    if (ttMove != Move::NO_MOVE && !pos_.isLegal(ttMove)) ttMove = Move(Move::NO_MOVE);

    int bestScore, eval = VALUE_NONE, rawEval = VALUE_NONE;
    if (inCheck) {
        bestScore = -VALUE_INF;
    } else {
        rawEval = (ttHit && tte.eval != VALUE_NONE && std::abs(tte.eval) < VALUE_TB_WIN_IN_MAX_PLY) ? tte.eval : nodeEval(ply);
        eval = correctedEval(rawEval, ply);
        bestScore = eval;
        if (ttHit && ttScore != VALUE_NONE && std::abs(ttScore) < VALUE_TB_WIN_IN_MAX_PLY &&
            ((tte.bound == BOUND_LOWER && ttScore > eval) || (tte.bound == BOUND_UPPER && ttScore < eval)))
            bestScore = ttScore;
        if (bestScore >= beta) {
            if (!ttHit) tt_.store(key, Move(Move::NO_MOVE), scoreToTT(bestScore, ply), rawEval, -1, BOUND_LOWER, ttPv);
            return bestScore;
        }
        if (bestScore > alpha) alpha = bestScore;
    }

    // Quiet checks only at the first quiescence ply (keeps the tree finite).
    MovePicker mp(pos_, ttMove, qply == 0);
    Move bestMove(Move::NO_MOVE);
    int moveCount = 0;
    const int origAlpha = alpha;

    for (Move m = mp.next(); m != Move::NO_MOVE; m = mp.next()) {
        ++moveCount;
        if (!inCheck && bestScore > -VALUE_TB_WIN_IN_MAX_PLY) {
            if (feature::SeePruning && !pos_.seeGe(m, 0)) continue;  // SEE pruning in quiescence (FR-02)
        }
        if (feature::ContinuationCorrection) movedPiece_[ply + 2] = static_cast<int>(pos_.pieceOn(m.from()).internal());
        pos_.makeMove(m);
        currentMove_[ply] = m;
        const int v = -qsearch<PV>(-beta, -alpha, ply + 1, qply + 1);
        pos_.unmakeMove(m);
        if (stopped()) return 0;

        if (v > bestScore) {
            bestScore = v;
            if (v > alpha) {
                bestMove = m;
                if (PV) updatePv(ply, m);
                if (v >= beta) break;
                alpha = v;
            }
        }
    }

    if (inCheck && moveCount == 0) return matedIn(ply);

    const Bound bound = bestScore >= beta ? BOUND_LOWER : (PV && bestScore > origAlpha ? BOUND_EXACT : BOUND_UPPER);
    tt_.store(key, bestMove, scoreToTT(bestScore, ply), rawEval, 0, bound, ttPv);
    return bestScore;
}

template int Worker::search<true>(int, int, int, int, bool);
template int Worker::search<false>(int, int, int, int, bool);

// ---------------------------------------------------------------------------------------------
// SearchManager

SearchManager::SearchManager(TranspositionTable& tt, int firstThread) : tt_(tt), firstThread_(firstThread) { setThreads(1); }

SearchManager::~SearchManager() {
    stop();
    wait();
}

void SearchManager::setThreads(int n) {
    n = std::clamp(n, 1, 256);
    while (static_cast<int>(workers_.size()) < n) workers_.push_back(std::make_unique<Worker>(*this, static_cast<int>(workers_.size())));
    while (static_cast<int>(workers_.size()) > n) workers_.pop_back();
}

void SearchManager::clear() {
    for (auto& w : workers_) w->clear();
    tauntPrev_ = TAUNT_NO_PREVIOUS;
    prevSearchScore_ = VALUE_NONE;
}

std::uint64_t SearchManager::totalNodes() const {
    std::uint64_t n = 0;
    for (const auto& w : workers_) n += w->nodes.load(std::memory_order_relaxed);
    return n;
}

std::uint64_t SearchManager::totalTbHits() const {
    std::uint64_t n = 0;
    for (const auto& w : workers_) n += w->tbHits.load(std::memory_order_relaxed);
    return n;
}

void SearchManager::start(const Position& pos, const SearchLimits& lim, const SearchSettings& set,
                          std::function<void(Move, Move)> onDone) {
    wait();
    startTime.store(nowMs(), std::memory_order_relaxed);
    limits = lim;
    settings = set;
    // A fixed depth or node count is not played like a human, even with a clock (SPEC EXT-11).
    if (limits.depth > 0 || limits.nodes > 0) settings.simulateThinking = false;
    stopFlag.store(false);
    stopRequested_ = false;
    ponderMode.store(lim.ponder);
    setEvalKnowledge(set.knowledge);
    searching_.store(true);
    mainThread_ = NativeThread([this, pos, cb = std::move(onDone)]() mutable { run(pos, std::move(cb)); });
}

void SearchManager::stop() {
    {
        std::lock_guard<std::mutex> lock(mtx_);
        stopFlag.store(true);
        stopRequested_ = true;
        ponderMode.store(false);
    }
    cv_.notify_all();
}

void SearchManager::ponderhit() {
    {
        std::lock_guard<std::mutex> lock(mtx_);
        // The time budget starts now; the search continues with the normal limits.
        startTime.store(nowMs(), std::memory_order_relaxed);
        ponderMode.store(false);
    }
    cv_.notify_all();
}

void SearchManager::wait() {
    if (mainThread_.joinable()) mainThread_.join();
}

// The best move wins back at least a pawn on the square of the opponent's last capture, has not
// changed in the last three iterations (with fewer: in all) and no other line comes close (FR-168).
bool SearchManager::obviousRecapture(Move best) const {
    return best == lastBest_ && bestStableCount_ >= std::min(2, iterations_ - 1) &&
           (secondGap_ < 0 || secondGap_ >= 50) && rootPos_->isRecapture(best) && rootPos_->seeGe(best, 100);
}

// Simulated thinking time (FR-98, FR-168, SPEC EXT-11): time after which bestmove is sent at the
// earliest. A forced move, a book move and an obvious recapture take 10-30 % of the planned time,
// other moves 50-100 %, plus up to 75 % for a difficult decision. The random share is reproducible
// from RandomSeed and position.
TimePoint SearchManager::simulatedTime(const Position& pos, Move best) const {
    std::uint64_t h = (settings.randomSeed ^ pos.key()) + 0x9E3779B97F4A7C15ULL;
    h = (h ^ (h >> 30)) * 0xBF58476D1CE4E5B9ULL;
    h = (h ^ (h >> 27)) * 0x94D049BB133111EBULL;
    h ^= h >> 31;
    TimePoint permille;
    if (workers_[0]->rootMoves.size() == 1 || obviousRecapture(best)) {
        permille = 100 + static_cast<TimePoint>(h % 201);
    } else {
        double difficulty = std::min(1.0, swing_);
        if (secondGap_ >= 0) difficulty = std::max(difficulty, 1.0 - secondGap_ / 30.0);
        // Nobody ponders long in time trouble.
        const int us = static_cast<int>(pos.sideToMove());
        const int calm = 100 - timeTrouble(limits.time[us], limits.inc[us], limits.movestogo);
        permille = 500 + static_cast<TimePoint>(h % 501) + static_cast<TimePoint>(750 * difficulty * calm / 100);
    }
    const TimePoint target = std::max(settings.minThinkingTime, timeLimits.optimum * permille / 1000);
    return std::min(timeLimits.maximum, target);
}

// FR-157: factor for the soft limit, falling with the best move's share of the nodes. In 600 game
// positions the best move changed later in 40 % of the cases with a share below 0.2 and in 7 %
// above 0.9. The factor is 1 at the average share (0.77), so the total time per game stays the same.
constexpr int NODE_SHARE_MIN_DEPTH = 6;
constexpr double NODE_SHARE_BASE = 1.92, NODE_SHARE_SLOPE = 1.2, NODE_SHARE_MIN = 0.6, NODE_SHARE_MAX = 1.6;

bool SearchManager::shouldStopAfterIteration(int depth, Move best, int score, double bestShare) {
    // go mate n: stop as soon as a mate in <= n moves is found.
    if (limits.mate > 0 && score >= VALUE_MATE - (2 * limits.mate - 1)) return true;

    if (best == lastBest_) ++bestStableCount_;
    else bestStableCount_ = 0;
    // FR-148 (Stockfish 11 bestMoveInstability): best move changes per thread, an older iteration counts
    // half as much. Counted before the returns below, so that pondering does not pile them up.
    if (feature::SharedInstability && workers_.size() > 1) {
        int changes = 0;
        for (auto& w : workers_) changes += w->bestMoveChanges.exchange(0, std::memory_order_relaxed);
        instability_ = instability_ / 2 + static_cast<double>(changes) / static_cast<double>(workers_.size());
    }
    if (settings.simulateThinking) {  // difficulty of the decision (FR-168)
        iterations_ = depth;
        swing_ = swing_ / 2 + (depth > 1 && best != lastBest_ ? 1 : 0);
        const auto& rms = workers_[0]->rootMoves;
        secondGap_ = settings.multiPV > 1 && rms.size() > 1 ? std::max(0, rms[0].score - rms[1].score) : -1;
        if (std::abs(score) >= VALUE_MATE_IN_MAX_PLY) swing_ = 0, secondGap_ = -1;  // nothing left to weigh up
    }
    lastBest_ = best;

    const bool mate = std::abs(score) >= VALUE_MATE_IN_MAX_PLY;
    if (mate && score == lastMateScore_) ++mateStableCount_;
    else mateStableCount_ = 0;
    lastMateScore_ = mate ? score : 0;

    if (ponderMode.load() || limits.infinite || !timeLimits.fromClock) return false;

    // Forced move: play it at once (FR-34).
    if (workers_[0]->rootMoves.size() == 1) return true;
    // Mate whose length did not change over two iterations (FR-34).
    if (mate && mateStableCount_ >= 1) return true;

    // Soft limit, scaled by best move stability (TIM-04).
    double factor = 1.0;
    if (bestStableCount_ == 0) factor = 1.5;
    else if (bestStableCount_ >= 6) factor = 0.6;
    else if (bestStableCount_ >= 3) factor = 0.8;
    // FR-148: with several threads the changes of all of them count instead.
    if (feature::SharedInstability && workers_.size() > 1)
        factor = std::clamp(INSTABILITY_BASE + INSTABILITY_SLOPE * instability_, 0.6, 1.5);
    // ME-131 (Stockfish 11 fallingEval): a score that drops against the previous search and the
    // previous iteration earns more time, a rising one a little less (factor 0.5 to 1.5).
    if (feature::FallingEvalTime && std::abs(score) < VALUE_TB_WIN_IN_MAX_PLY) {
        const int ps = prevSearchScore_ != VALUE_NONE ? prevSearchScore_ : score;
        const int pi = prevIterScore_ != VALUE_NONE ? prevIterScore_ : score;
        const double falling = std::clamp((332.0 + 6.0 * (ps - score) + 6.0 * (pi - score)) / 332.0 * 0.5 + 0.5, 0.75, 1.5);
        factor *= falling;
    }
    prevIterScore_ = score;
    if (feature::NodeShareTime && depth >= NODE_SHARE_MIN_DEPTH && bestShare >= 0.0)
        factor *= std::clamp(NODE_SHARE_BASE - NODE_SHARE_SLOPE * bestShare, NODE_SHARE_MIN, NODE_SHARE_MAX);
    const bool obvious = settings.simulateThinking && obviousRecapture(best);  // FR-168
    if (obvious) factor = 0.3;
    // The factors above must not undercut Minimum Thinking Time (FR-97, ME-210); the hard limit still wins.
    const TimePoint soft = std::max<TimePoint>(settings.minThinkingTime, static_cast<TimePoint>(timeLimits.optimum * factor));
    // ME-260: a changed best move earns a running iteration more time, but only from depth 2 on, as
    // depth 1 has nothing to compare with. A stable one never cuts an iteration short,
    // only an obvious recapture does.
    softLimit_ = obvious ? soft : depth > 1 ? std::max(timeLimits.optimum, soft) : timeLimits.optimum;
    return tmElapsed() >= std::min<TimePoint>(timeLimits.maximum, soft);
}

TimePoint SearchManager::iterationLimit(int depth) const {
    if (depth <= 1 || settings.npsLimit <= 0 || !timeLimits.fromClock || limits.infinite) return timeLimits.maximum;
    // From depth 5 on an iteration rarely takes much longer than planned. Cutting it at the soft
    // limit too cost about 70 Elo at 2000 and 2400, so it gets twice that time.
    return std::min(timeLimits.maximum, depth >= 5 ? 2 * softLimit_ : softLimit_);
}

void SearchManager::run(Position pos, std::function<void(Move, Move)> onDone) {
    // Apply thread count (OPT-03: changed values take effect with the next search).
    setThreads(settings.npsLimit > 0 ? 1 : settings.threads);

    Movelist legal;
    pos.legalMoves(legal);
    std::vector<Move> moves;
    for (const auto& m : legal) {
        if (limits.searchmoves.empty() ||
            std::find(limits.searchmoves.begin(), limits.searchmoves.end(), m) != limits.searchmoves.end())
            moves.push_back(m);
    }
    if (moves.empty() && !limits.searchmoves.empty())
        for (const auto& m : legal) moves.push_back(m);

    const Color us = pos.sideToMove();
    timeLimits = computeTimeLimits(limits.time[static_cast<int>(us)], limits.inc[static_cast<int>(us)], limits.movestogo,
                                   limits.movetime, settings.moveOverhead, settings.slowMover, limits.clockGiven,
                                   settings.minThinkingTime);
    lastBest_ = Move(Move::NO_MOVE);
    bestStableCount_ = mateStableCount_ = lastMateScore_ = 0;
    prevIterScore_ = VALUE_NONE;
    softLimit_ = timeLimits.optimum;
    instability_ = 0;
    swing_ = 0;
    secondGap_ = -1;
    iterations_ = 0;
    rootPos_ = &pos;

    Move best(Move::NO_MOVE), ponder(Move::NO_MOVE);
    if (moves.empty()) {
        if (!silent_ && !xboard_) out::line(pos.inCheck() ? "info depth 0 score mate 0" : "info depth 0 score cp 0");
    } else {
        tt_.newSearch();
        // Syzygy at the root (TB-03): DTZ keeps only the moves that preserve the best result
        // under the 50-move rule.
        rootTbWdl_ = NO_TB;
        swindleActive_ = false;
        bool rootTbHit = false;
        if (settings.useSyzygy && limits.searchmoves.empty() && limits.mate == 0) {
            std::vector<Move> keep;
            int wdl = 0;
            if (tb::probeRoot(pos, keep, wdl, settings.tbRule50, settings.tbProbeLimit)) {
                moves = keep;
                rootTbWdl_ = wdl;
                rootTbHit = true;
                // Swindle (FR-113, SPEC EXT-50): in a drawn or lost game the root keeps only the
                // moves that hold the result (draw) or resist longest (largest DTZ); below the
                // root the tablebases and bitbases are switched off, so that the evaluation
                // picks the move with the most practical chances. Not in analysis.
                swindleActive_ = settings.swindle && wdl <= 0 && moves.size() > 1 && !limits.infinite &&
                                 !settings.analyseMode;
            }
        }
        sysmem::bindThread(firstThread_);  // FR-107: main search thread, normally on the first NUMA node
        for (auto& w : workers_) w->startSearch(pos, moves);
        if (rootTbHit) workers_[0]->tbHits.fetch_add(moves.size(), std::memory_order_relaxed);
        std::vector<NativeThread> helpers;
        if (limits.mate > 0) {
            workers_[0]->mateSearch();
        } else if (settings.useMcts) {
            // MCTS (FR-96) runs on the main thread only.
            workers_[0]->mcts();
        } else {
            for (std::size_t i = 1; i < workers_.size(); ++i) helpers.emplace_back([this, i] {
                sysmem::bindThread(firstThread_ + static_cast<int>(i));  // FR-107
                workers_[i]->iterativeDeepening();
            });
            workers_[0]->iterativeDeepening();
        }

        // With "go infinite" or while pondering, bestmove is only sent after stop / ponderhit.
        {
            std::unique_lock<std::mutex> lock(mtx_);
            cv_.wait(lock, [&] { return stopFlag.load() || (!limits.infinite && !ponderMode.load()); });
            // Simulated thinking time (FR-98, SPEC EXT-11): with limited strength and a clock, a
            // search that ended early waits, also after an iteration cut short by the time limit.
            // "stop" ends the wait at once.
            if (settings.simulateThinking && timeLimits.fromClock && !limits.infinite) {
                const TimePoint target = simulatedTime(pos, workers_[0]->rootMoves[0].move);
                while (!stopRequested_ && elapsed() < target)
                    cv_.wait_for(lock, std::chrono::milliseconds(std::max<TimePoint>(1, target - elapsed())));
            }
        }
        stopFlag.store(true);
        for (auto& t : helpers) t.join();

        // Lazy SMP voting (FR-92, as in Stockfish 11): every thread votes for its best move,
        // weighted by score and completed depth; a proven win is preferred. Only with
        // MultiPV = 1 and without a depth limit, so that fixed-depth results stay reproducible.
        std::size_t bestIdx = 0;
        if (feature::ThreadVoting && !settings.useMcts && workers_.size() > 1 && settings.multiPV == 1 && limits.depth == 0) {
            auto valid = [&](std::size_t i) {
                return workers_[i]->completedDepth > 0 && !workers_[i]->rootMoves.empty() &&
                       workers_[i]->rootMoves[0].score != -VALUE_INF;
            };
            int minScore = VALUE_INF;
            for (std::size_t i = 0; i < workers_.size(); ++i)
                if (valid(i)) minScore = std::min(minScore, workers_[i]->rootMoves[0].score);
            std::vector<std::pair<Move, std::int64_t>> votes;
            auto voteOf = [&](Move m) -> std::int64_t& {
                for (auto& v : votes)
                    if (v.first == m) return v.second;
                votes.emplace_back(m, 0);
                return votes.back().second;
            };
            for (std::size_t i = 0; i < workers_.size(); ++i)
                if (valid(i))
                    voteOf(workers_[i]->rootMoves[0].move) +=
                        static_cast<std::int64_t>(workers_[i]->rootMoves[0].score - minScore + 14) * workers_[i]->completedDepth;
            if (valid(0)) {
                for (std::size_t i = 1; i < workers_.size(); ++i) {
                    if (!valid(i)) continue;
                    const int bestScore = workers_[bestIdx]->rootMoves[0].score;
                    const int score = workers_[i]->rootMoves[0].score;
                    if (bestScore >= VALUE_TB_WIN_IN_MAX_PLY) {
                        if (score > bestScore) bestIdx = i;
                    } else if (score >= VALUE_TB_WIN_IN_MAX_PLY ||
                               voteOf(workers_[i]->rootMoves[0].move) > voteOf(workers_[bestIdx]->rootMoves[0].move)) {
                        bestIdx = i;
                    }
                }
            }
            if (bestIdx != 0) workers_[bestIdx]->reportBestLine();
        }

        const auto& rms = workers_[bestIdx]->rootMoves;
        best = rms[0].move;
        if (rms[0].pv.size() > 1) {
            ponder = rms[0].pv[1];
        } else {
            pos.makeMove(best);
            TTData tte;
            if (tt_.probe(pos.key(), tte) && pos.isLegal(tte.move)) ponder = tte.move;
            pos.unmakeMove(best);
        }
        // Skill Level (FR-81, SPEC EXT-44), as Stockfish 11: among the MultiPV lines a weaker move
        // wins with a random push that grows as the level falls; never when a mate is on the board.
        if (settings.skillLevel < 20 && !settings.useMcts && rms.size() > 1 && rms[0].score != -VALUE_INF &&
            std::abs(rms[0].score) < VALUE_MATE_IN_MAX_PLY) {
            std::size_t n = std::min<std::size_t>(rms.size(), static_cast<std::size_t>(std::max(1, settings.multiPV)));
            while (n > 1 && rms[n - 1].score == -VALUE_INF) --n;
            const int top = rms[0].score;
            const int delta = std::min(top - rms[n - 1].score, 60);  // Stockfish: PawnValueMg (128 internal = 60 cp)
            const int weakness = 120 - 2 * settings.skillLevel;
            std::uint64_t h = (settings.randomSeed ^ pos.key()) + 0xD1B54A32D192ED03ULL;
            int maxScore = -VALUE_INF;
            std::size_t pick = 0;
            for (std::size_t i = 0; i < n; ++i) {
                h = (h ^ (h >> 30)) * 0xBF58476D1CE4E5B9ULL;
                h = (h ^ (h >> 27)) * 0x94D049BB133111EBULL;
                h ^= h >> 31;
                const int push = (weakness * (top - rms[i].score) + delta * static_cast<int>(h % weakness)) / 128;
                if (rms[i].score + push >= maxScore) {
                    maxScore = rms[i].score + push;
                    pick = i;
                }
            }
            if (pick != 0) {
                best = rms[pick].move;
                ponder = rms[pick].pv.size() > 1 ? rms[pick].pv[1] : Move(Move::NO_MOVE);
            }
        }
        // Human errors (FR-121, SPEC EXT-55), as MadChess: every MultiPV move gets a random error
        // of up to MoveError cp (BlunderError with BlunderPercent % probability) and the move with
        // the highest sum is played; a weaker move only wins inside that window. Never with a mate.
        if ((settings.moveError > 0 || settings.blunderError > 0) && !settings.useMcts && rms.size() > 1 &&
            rms[0].score != -VALUE_INF && std::abs(rms[0].score) < VALUE_MATE_IN_MAX_PLY) {
            std::uint64_t h = (settings.randomSeed ^ pos.key()) + 0x9E3779B97F4A7C15ULL;
            auto next = [&h]() {
                h += 0x9E3779B97F4A7C15ULL;
                std::uint64_t z = h;
                z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
                z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
                return z ^ (z >> 31);
            };
            const bool blunder = settings.blunderPercent > 0 && static_cast<int>(next() % 100) < settings.blunderPercent;
            const int window = blunder ? std::max(settings.blunderError, settings.moveError) : settings.moveError;
            if (window > 0) {
                std::size_t n = std::min<std::size_t>(rms.size(), static_cast<std::size_t>(std::max(1, settings.multiPV)));
                while (n > 1 && rms[n - 1].score == -VALUE_INF) --n;
                const Move chosen = best;
                std::size_t cur = 0;
                for (std::size_t i = 0; i < n; ++i)
                    if (rms[i].move == chosen) cur = i;
                int bestSum = -VALUE_INF;
                std::size_t pick = cur;
                for (std::size_t i = 0; i < n; ++i) {
                    if (std::abs(rms[i].score) >= VALUE_MATE_IN_MAX_PLY) continue;
                    const int sum = rms[i].score + static_cast<int>(next() % static_cast<std::uint64_t>(window + 1));
                    if (sum > bestSum) {
                        bestSum = sum;
                        pick = i;
                    }
                }
                if (pick != cur) {
                    best = rms[pick].move;
                    ponder = rms[pick].pv.size() > 1 ? rms[pick].pv[1] : Move(Move::NO_MOVE);
                }
            }
        }
        lastRootMoves_ = rms;
        if (!rms.empty() && std::abs(rms[0].score) < VALUE_TB_WIN_IN_MAX_PLY) prevSearchScore_ = rms[0].score;
        lastDepth_ = workers_[bestIdx]->completedDepth;
    }

    if (moves.empty()) {
        std::unique_lock<std::mutex> lock(mtx_);
        cv_.wait(lock, [&] { return stopFlag.load() || (!limits.infinite && !ponderMode.load()); });
    }

    lastBestMove_ = best;
    std::string bestLine;
    if (!silent_ && !xboard_) {
        if (best == Move::NO_MOVE) {
            bestLine = "bestmove 0000";
        } else {
            if (settings.taunting && !lastRootMoves_.empty() && !consoleStyle_) {
                const int v = std::clamp(lastRootMoves_[0].score, -1000, 1000);
                out::line("info string " + tauntText(v, tauntPrev_, pos.isCapture(best), pos.key() ^ totalNodes()));
                tauntPrev_ = v;
            }
            bestLine = "bestmove " + pos.toUciOut(best);
            if (ponder != Move::NO_MOVE) {
                pos.makeMove(best);
                bestLine += " ponder " + pos.toUciOut(ponder);
                pos.unmakeMove(best);
            }
        }
    }
    // The search counts as finished before "bestmove" is sent: the GUI may answer at once, for
    // example with "Save Hash to File" (ME-214). Nothing below touches the hash or the workers.
    searching_.store(false);
    if (!bestLine.empty()) out::line(bestLine);
    if (onDone) onDone(best, ponder);
}

}  // namespace sice
