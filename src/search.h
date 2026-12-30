// SiCE – layer 4: search (iterative deepening, PVS, quiescence, Lazy SMP).
#pragma once

#include <array>
#include <atomic>
#include <condition_variable>
#include <cstdint>
#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include "nativethread.h"
#include "movepick.h"
#include "evaluate.h"
#include "position.h"
#include "timeman.h"
#include "tt.h"

namespace sice {

constexpr int VALUE_DRAW = 0;
constexpr int VALUE_MATE = 32000;
constexpr int VALUE_INF = 32001;
constexpr int VALUE_NONE = 32002;
constexpr int VALUE_MATE_IN_MAX_PLY = VALUE_MATE - MAX_PLY;
constexpr int VALUE_TB_WIN = 20000;  // Syzygy win (shown as cp >= 10000)
constexpr int VALUE_TB_WIN_IN_MAX_PLY = VALUE_TB_WIN - MAX_PLY;
constexpr int ARMAGEDDON_DRAW = 3000;  // value of a draw in Armageddon mode (FR-101)

inline int mateIn(int ply) { return VALUE_MATE - ply; }
inline int matedIn(int ply) { return -VALUE_MATE + ply; }

// Human-readable score from the side to move's view: "+0.35", "-1.20", "#3" (mate in 3),
// "-#2" (mated in 2). Used by the console mode (FR-112).
std::string formatScore(int v);

// Parameters of "go" (SPEC UCI-05, section 6).
struct SearchLimits {
    TimePoint time[2] = {0, 0};  // wtime, btime
    TimePoint inc[2] = {0, 0};   // winc, binc
    bool clockGiven = false;
    int movestogo = 0;
    TimePoint movetime = 0;
    int depth = 0;
    std::uint64_t nodes = 0;
    int mate = 0;
    bool infinite = false;
    bool ponder = false;
    std::vector<Move> searchmoves;
};

// Settings taken from UCI options / profile at the start of a search.
struct SearchSettings {
    int threads = 1;
    int multiPV = 1;
    TimePoint moveOverhead = 50;
    int slowMover = 100;
    int contempt = 0;
    bool whiteContempt = false;  // White Contempt (FR-119): contempt from White's point of view
    int fiftyPlies = 100;        // FiftyMoveDistance (FR-115) in plies
    int multiPvCp = 0;           // MultiPV_cp (FR-116): hide MultiPV lines this much worse; 0 = off
    bool swindle = false;        // Swindle (FR-113): in TB draws and losses search without TB below the root
    bool analyseMode = false;    // UCI_AnalyseMode: Swindle stays off in analysis
    bool detectFortress = false;  // Detect Fortress (FR-172): hint in analysis, the search stays the same
    bool avoidRepetitions = false;  // Avoid Repetitions (FR-180): in analysis the winning side makes progress
    bool showWdl = false;  // UCI_ShowWDL (FR-54)
    bool normalizeEval = false;  // NormalizeEval (FR-117): +1.00 = 50 % win chance in the output
    bool printPv = true;   // PrintPv (Rodent, FR-56): info lines with the PV
    bool taunting = false; // Taunting (FR-82)
    // Strength and style (SPEC section 11)
    std::int64_t npsLimit = 0;
    bool npsFromElo = false;  // npsLimit comes from UCI_Elo, not from the option NpsLimit
    int evalBlur = 0;
    int searchSkill = 10;
    int selectivity = 175;
    int maxDepth = 0;  // 0 = unlimited (Elo limitation)
    int skillLevel = 20;  // Skill Level (FR-81): below 20 a weaker move is picked from MultiPV lines
    int knowledge = 100;     // FR-121: percentage of the positional evaluation terms
    int moveError = 0;       // FR-121 MoveError: random error window in cp for the root move choice
    int blunderError = 0;    // FR-121 BlunderError: the window with probability blunderPercent
    int blunderPercent = 0;  // FR-121 BlunderPercent
    std::uint64_t randomSeed = 0;
    bool useSyzygy = false;
    int tbProbeDepth = 1;    // FR-53 SyzygyProbeDepth: minimum depth for probes in the search
    int tbProbeLimit = 7;    // FR-53 SyzygyProbeLimit: maximum number of pieces
    bool tbRule50 = true;    // FR-53 Syzygy50MoveRule
    bool useBitbases = false;  // FR-105: built-in bitbases (up to 4 pieces) where Syzygy does not answer
    // Analysis switches (FR-95, SPEC EXT-06)
    bool tactical = false;     // Tactical Mode
    int tacticalThreads = 0;   // Tactical Threads (FR-178, SPEC EXT-95): helper threads in Tactical Mode
    bool useLmr = true;        // Use LMR
    bool useNullMove = true;   // Null Move Pruning
    int reduction = 100;       // Reduction: LMR strength in percent
    // Monte Carlo tree search (FR-96, SPEC EXT-09)
    bool useMcts = false;      // Use MCTS
    int mctsExplore = 4;       // MCTS Explore: UCT exploration constant in hundredths
    int mctsHashMb = 64;       // MCTS Hash: size of the tree in MB
    // Time management (FR-97, SPEC EXT-10)
    TimePoint minThinkingTime = 20;  // Minimum Thinking Time in ms
    int nodestime = 0;               // nodes per millisecond instead of the clock (0 = off)
    bool simulateThinking = false;   // FR-98: limited strength uses part of the clock time
    int armageddon = 0;              // FR-101: 0 off, 1 White must win, 2 Black must win
    int variety = 0;                 // FR-102: max. random root bonus in cp (0 = off)
    int minimalReporting = 0;        // FR-104: no info lines below this depth (0 = all)
};

// One node of the MCTS tree (mcts.cpp).
struct MctsNode {
    Move move{Move::NO_MOVE};
    std::uint32_t firstChild = 0;
    std::uint32_t visits = 0;
    double valueSum = 0.0;          // sum of results from the view of the side that made move
    std::uint16_t numChildren = 0;
    std::int16_t provenDist = 0;    // plies to mate if proven
    std::int8_t proven = 0;         // side to move at this node: 1 wins, -1 loses (mate), 0 open
    bool expanded = false;
    bool terminal = false;
};

struct RootMove {
    explicit RootMove(Move m) : move(m) { pv.push_back(m); }
    Move move;
    int score = -VALUE_INF;
    int previousScore = -VALUE_INF;
    int seldepth = 0;
    int varietyBonus = 0;  // FR-102: random bonus added to this root move's score in the search
    std::uint64_t nodes = 0;  // FR-157: nodes below this move in the current iteration
    std::vector<Move> pv;
    bool operator<(const RootMove& o) const {
        return score != o.score ? score > o.score : previousScore > o.previousScore;
    }
};

class SearchManager;
class Worker;

// Breadcrumb (FR-148, SPEC EXT-93): the thread that is searching a node near the root, and its key.
struct Breadcrumb {
    std::atomic<const Worker*> owner{nullptr};
    std::atomic<Key> key{0};
};

// One Lazy SMP search thread. All threads share only the transposition table.
class Worker {
   public:
    Worker(SearchManager& mgr, int id);
    void clear();  // history and killers (ucinewgame)
    void startSearch(const Position& root, const std::vector<Move>& rootMoves);
    void iterativeDeepening(int maxIteration = MAX_PLY);
    void mateSearch();  // "go mate n" (FR-165), main thread only
    void mcts();  // alternative search mode (FR-96), main thread only
    // Prints the line of rootMoves[0] (used when another thread's move is played, FR-92).
    void reportBestLine();

    std::atomic<std::uint64_t> nodes{0};
    std::atomic<std::uint64_t> tbHits{0};
    std::atomic<int> bestMoveChanges{0};  // FR-148: since the main thread's last iteration
    std::vector<RootMove> rootMoves;
    int completedDepth = 0;
    int seldepth = 0;

   private:
    template <bool PV>
    int search(int alpha, int beta, int depth, int ply, bool cutNode);
    template <bool PV>
    int qsearch(int alpha, int beta, int ply, int qply);
    int evaluateNode();
    int nodeEval(int ply);  // evaluateNode, or the derived value after a null move (ME-174)
    int drawValue() const;
    void updatePv(int ply, Move m);
    void checkTime();
    bool stopped() const;
    // Lines with depth below Minimal Reporting (FR-104) are skipped unless force is set.
    void reportPv(int depth, int alpha, int beta, int pvIdx, bool force = false);
    void reportXboard(int depth, int alpha, int beta, int onlyIdx);
    bool fortressWanted() const;
    void checkFortress(int depth);
    // Avoid Repetitions (FR-180, SPEC EXT-89)
    void chooseProgressSide();
    bool returnsToEarlierSetup(int ply);
    static Key progressKey(int side) { return side < 0 ? 0 : side == 0 ? 0x6A09E667F3BCC908ULL : 0xBB67AE8584CAA73BULL; }
    // The scores depend on the option, so these searches have hash entries of their own.
    Key ttKey() const { return pos_.key() ^ progressKey(progressSide_); }
    void addNode() { nodes.store(nodes.load(std::memory_order_relaxed) + 1, std::memory_order_relaxed); }

    SearchManager& mgr_;
    TranspositionTable& tt_;
    int id_;
    bool tactical_ = false;  // this thread searches with less pruning (FR-95, FR-178), fixed for a search
    Position pos_;
    Color rootColor_ = Color::WHITE;
    int nmpMinPly_ = 0;              // null move verification (FR-90): no null move for
    Color nmpColor_ = Color::WHITE;  // nmpColor_ before this ply
    int rootDepth_ = 0;
    int pvIdx_ = 0;

    KillerTable killers_;
    HistoryTable history_;
    // FR-09, FR-13: continuation history (about 1.3 MB, on the heap), counter moves, capture
    // history. contRow_[ply + 2] is the continuation row of the move made at ply (ply -2 and
    // -1 are the "no move" row).
    std::unique_ptr<ContinuationHistory> contHist_;
    CounterMoveTable counterMoves_;
    CaptureHistory captureHistory_;
    // FR-158: low-ply history, reduction of the move being searched at ply (0 = not reduced)
    LowPlyHistoryTable lowPlyHistory_;
    static constexpr int HINDSIGHT_REDUCTION = 3;  // plies: from this reduction on the depth may grow
    static constexpr int HINDSIGHT_MARGIN = 60;    // cp: evaluation change that costs one ply
    int reduction_[MAX_PLY + 4] = {};
    void rewardQuiet(Move m, int ply, int bonus);
    // FR-15: correction history by side to move and pawn structure, in 1/256 centipawns.
    static constexpr int CORR_SIZE = 16384, CORR_GRAIN = 256, CORR_MAX = 64 * CORR_GRAIN;
    std::unique_ptr<int[]> corrHist_;
    int& corrEntry();
    // FR-156: further correction tables, empty unless their compile switch is on: by the pieces
    // of each colour, by the minor pieces and kings, by the last two moves (piece and target).
    static constexpr int CONT_CORR_SLOTS = 13 * 64;
    // Weights in 1/64: the proportions come from a least-squares fit of the entries to search results,
    // the sum of the five (NONPAWN counts twice) is 64. Every entry learns the whole difference between
    // search and evaluation, and the search results already contain the correction: with a sum above 1
    // the correction can feed on itself in the course of a game (ME-843; before: 36, 28, 13, 14).
    // The pawn table counts fully when it is alone.
    static constexpr int CORR_WEIGHT_PAWN_ALONE = 64, CORR_WEIGHT_PAWN = 19, CORR_WEIGHT_NONPAWN = 15;
    static constexpr int CORR_WEIGHT_MINOR = 7, CORR_WEIGHT_CONT = 8;
    static_assert(CORR_WEIGHT_PAWN + 2 * CORR_WEIGHT_NONPAWN + CORR_WEIGHT_MINOR + CORR_WEIGHT_CONT <= 64);
    std::vector<int> nonPawnCorr_, minorCorr_, contCorr_;
    int& nonPawnCorrEntry(Color c);
    int& minorCorrEntry();
    int& contCorrEntry(int ply);
    int correctedEval(int raw, int ply);
    void updateCorrection(int raw, int best, int depth, int ply);
    ContinuationHistory::Row* contRow_[MAX_PLY + 6];
    int movedPiece_[MAX_PLY + 6];  // piece (0-11, 12 = none) of the move made at ply, at [ply + 2]
    void setContRow(int ply, Move m);
    Move pv_[MAX_PLY + 2][MAX_PLY + 2];
    int pvLen_[MAX_PLY + 2];
    int staticEval_[MAX_PLY + 4];
    int nullEval_[MAX_PLY + 4];  // ME-174: evaluation of the node after a null move, from the parent
    Move currentMove_[MAX_PLY + 4];
    Move excludedMove_[MAX_PLY + 4];  // FR-10: move left out by the singular extension search
    int dynContempt_ = 0;  // ME-128: added to the contempt of this search iteration
    bool capturedAt_[MAX_PLY + 4] = {};  // ME-130: the move made at ply was a capture
    int doubleExt_[MAX_PLY + 4] = {};     // ME-130: double extensions on the path up to ply
    int reductions_[64][64];
    EvalCache evalCache_;  // pawn hash and eval cache (FR-21)
    std::vector<MctsNode> mctsTree_;
    std::string lastMateLine_;  // console analysis: a known mate line is printed once
    // Detect Fortress (FR-172): scores of the last iterations with the number of captures and pawn
    // moves of the stronger side in the main line, first depth that counts, and the
    // score at the time of the hint (VALUE_NONE = no hint is active)
    std::vector<std::pair<int, int>> fortressScores_;
    int fortressFrom_ = 1;
    int fortressHint_ = VALUE_NONE;
    // Avoid Repetitions (FR-180): the winning side (0 White, 1 Black, -1 = option not active), whether
    // it was given up in this search, and the setup of that side's pieces at each ply of the path
    int progressSide_ = -1;
    bool progressGivenUp_ = false;
    std::uint64_t setupKey_[MAX_PLY + 4];
    bool setupInCheck_[MAX_PLY + 4];
};

class SearchManager {
   public:
    // Uses the shared table TT by default. Searches that run at the same time (datagen, FR-160) have
    // a manager and a table each; firstThread is the index of the main thread for the NUMA binding.
    explicit SearchManager(TranspositionTable& tt = TT, int firstThread = 0);
    ~SearchManager();

    // Starts a search asynchronously. When it ends, "bestmove" is printed and onDone is called
    // with the best move (NO_MOVE if there is no legal move).
    void start(const Position& pos, const SearchLimits& limits, const SearchSettings& settings,
               std::function<void(Move best, Move ponder)> onDone = nullptr);
    void stop();
    void ponderhit();
    void wait();
    bool searching() const { return searching_.load(); }
    void clear();                 // ucinewgame: history, killers (the TT is cleared by the caller)
    void setThreads(int n);       // only while not searching
    std::uint64_t totalNodes() const;
    std::uint64_t totalTbHits() const;
    // Silent mode: no info/bestmove output (bench, console mode with own output).
    void setSilent(bool s) { silent_ = s; }
    // XBoard output (FR-110): thinking lines "<depth> <score> <cs> <nodes> <pv>" only when
    // post is on, no currmove, no bestmove (the caller prints "move" in onDone).
    // With console set (FR-112, console "analyze"), the same lines are printed readable:
    // "<depth>  <score in pawns or #n>  <seconds>s  <nodes>  <pv>".
    void setXboard(bool on, bool post, bool console = false) {
        xboard_ = on;
        xboardPost_ = post;
        consoleStyle_ = console;
    }
    bool consoleStyle() const { return consoleStyle_; }
    bool xboard() const { return xboard_; }
    bool xboardPost() const { return xboardPost_; }
    const std::vector<RootMove>& lastRootMoves() const { return lastRootMoves_; }
    // The move played by the last search. With Skill Level or human errors not always the best one.
    Move lastBestMove() const { return lastBestMove_; }
    // Syzygy result at the root (-2..2) of the running search, or NO_TB.
    static constexpr int NO_TB = 99;
    int rootTbWdl() const { return rootTbWdl_; }
    bool swindleActive() const { return swindleActive_; }
    int lastDepth() const { return lastDepth_; }

    TranspositionTable& tt() const { return tt_; }

    // Shared state read by workers
    SearchLimits limits;
    SearchSettings settings;
    TimeLimits timeLimits;
    // Written by ponderhit() while the workers read it (ME-268). ponderhit() sets it before it clears
    // ponderMode, so a worker that sees ponderMode == false also sees the new start time.
    std::atomic<TimePoint> startTime{0};
    std::atomic<bool> stopFlag{false};
    std::atomic<bool> ponderMode{false};
    bool silent() const { return silent_; }
    TimePoint elapsed() const { return nowMs() - startTime.load(std::memory_order_relaxed); }
    // Elapsed time for the time management: with nodestime (FR-97) and a clock, searched nodes
    // divided by nodestime, otherwise the real time.
    TimePoint tmElapsed() const {
        if (settings.nodestime > 0 && timeLimits.fromClock)
            return static_cast<TimePoint>(totalNodes() / static_cast<std::uint64_t>(settings.nodestime));
        return elapsed();
    }
    // Whether this thread searches with less pruning: all threads with Tactical Mode (FR-95), otherwise
    // the last Tactical Threads (FR-178). The main thread (0) is never one of those.
    bool tacticalThread(int id) const {
        return settings.tactical || (id > 0 && id >= static_cast<int>(workers_.size()) - settings.tacticalThreads);
    }
    // Entry for a node, or nullptr far from the root and with a single thread (FR-148).
    Breadcrumb* breadcrumb(Key key, int ply) {
        return ply < BREADCRUMB_PLIES && workers_.size() > 1 ? &breadcrumbs_[key % breadcrumbs_.size()] : nullptr;
    }
    // Called by the main worker after each iteration; returns true if the search should stop.
    // bestShare: part of the iteration's nodes spent on the best move (FR-157), < 0 = unknown.
    bool shouldStopAfterIteration(int depth, Move best, int score, double bestShare);
    // Time at which a running iteration of this depth is aborted: the hard limit; with NpsLimit and a
    // clock earlier, near the soft limit, because an iteration can take far longer than planned (ME-260).
    // Only for the main worker.
    TimePoint iterationLimit(int depth) const;
    // Whether the node limit slows this search down. The speed of a UCI_Elo level only matters if
    // time ends the search; with a fixed depth or node count and no clock it would just delay the
    // same move, by about 27 s for 1000 nodes at Elo 1200 (ME-452).
    bool throttled() const {
        const bool fixed = (limits.depth > 0 || limits.nodes > 0) && !timeLimits.active && !limits.infinite;
        return settings.npsLimit > 0 && !(settings.npsFromElo && fixed);
    }
    void onIterationBestMove(Move best) { (void)best; }

   private:
    void run(Position pos, std::function<void(Move, Move)> onDone);

    TranspositionTable& tt_;
    const int firstThread_;
    std::vector<std::unique_ptr<Worker>> workers_;
    NativeThread mainThread_;  // large stack (deep searches), see nativethread.h
    std::atomic<bool> searching_{false};
    std::mutex mtx_;
    std::condition_variable cv_;
    bool silent_ = false;
    bool xboard_ = false;
    bool xboardPost_ = true;
    bool consoleStyle_ = false;
    std::vector<RootMove> lastRootMoves_;
    Move lastBestMove_{Move::NO_MOVE};
    int tauntPrev_ = 1 << 30;  // TAUNT_NO_PREVIOUS; score of the previous search in this game (Taunting, FR-82)
    int rootTbWdl_ = NO_TB;
    bool swindleActive_ = false;  // FR-113: no tablebases or bitbases below the root in this search
    int lastDepth_ = 0;

    // Simulated thinking time by difficulty (FR-168, SPEC EXT-11)
    bool obviousRecapture(Move best) const;
    TimePoint simulatedTime(const Position& pos, Move best) const;
    double swing_ = 0;    // changes of the best move, an older iteration counts half as much
    int secondGap_ = -1;  // best minus second line in cp after the last iteration, -1 = unknown
    int iterations_ = 0;  // completed iterations
    const Position* rootPos_ = nullptr;  // only during run()
    bool stopRequested_ = false;  // stop() was called, guarded by mtx_

    // Iteration statistics for the soft time limit
    Move lastBest_{Move::NO_MOVE};
    int bestStableCount_ = 0;
    int lastMateScore_ = 0;
    int mateStableCount_ = 0;
    TimePoint softLimit_ = 0;  // ME-260: soft limit for the running iteration, at least the optimum
    // ME-131: score of the last iteration and of the previous search (VALUE_NONE = unknown)
    int prevIterScore_ = VALUE_NONE;
    int prevSearchScore_ = VALUE_NONE;

    // Lazy SMP (FR-148, SPEC EXT-93)
    static constexpr int BREADCRUMB_PLIES = 8;
    std::array<Breadcrumb, 1024> breadcrumbs_;
    static constexpr double INSTABILITY_BASE = 0.6, INSTABILITY_SLOPE = 0.6;
    double instability_ = 0;  // best move changes per thread, an older iteration counts half as much
};

// Formats a score for UCI: "cp <n>" or "mate <n>".
std::string scoreToUci(int score);
// FR-117: score in cp scaled so that 100 means a 50 % win chance at this game ply (SiCE's own
// win-rate model); mate and tablebase scores stay as they are.
int normalizedScore(int score, int ply);
// "w d l" in per mille for a score at the given game ply (UCI_ShowWDL, FR-54).
std::string wdlToUci(int score, int ply);

}  // namespace sice
