// SiCE – layer 4: Monte Carlo tree search as an alternative search mode (FR-96, SPEC EXT-09).
//
// UCT tree search on the main thread. A leaf is expanded completely; every new child gets a
// quiescence search as its first value (so a leaf is valued like a one-ply search with
// quiescence). Values are winning probabilities from the view of the side that made the move,
// converted from centipawns with 1 / (1 + exp(-cp / 400)). Mates found in the tree are proven
// exactly and shown as "score mate". The tree lives in a node pool of "MCTS Hash" MB; when it is
// full, leaves are only evaluated, no longer expanded. The move played is the most visited one.
#include <algorithm>
#include <cmath>

#include "search.h"

namespace sice {

namespace {

constexpr std::uint32_t NO_NODE = 0xFFFFFFFFu;

double toProb(int cp) {
    if (cp >= VALUE_MATE_IN_MAX_PLY) return 1.0;
    if (cp <= -VALUE_MATE_IN_MAX_PLY) return 0.0;
    return 1.0 / (1.0 + std::exp(-static_cast<double>(cp) / 400.0));
}

int toCp(double p) {
    p = std::clamp(p, 1e-6, 1.0 - 1e-6);
    const double cp = 400.0 * std::log(p / (1.0 - p));
    return static_cast<int>(std::lround(std::clamp(cp, -9999.0, 9999.0)));
}

}  // namespace

void Worker::mcts() {
    auto& tree = mctsTree_;
    const std::size_t want = std::max<std::size_t>(1024, static_cast<std::size_t>(mgr_.settings.mctsHashMb) * 1024 * 1024 / sizeof(MctsNode));
    if (tree.size() != want) {
        tree.clear();
        tree.shrink_to_fit();
        tree.resize(want);
    }
    std::uint32_t used = 1;
    const double explore = mgr_.settings.mctsExplore / 100.0;
    int maxTreeDepth = 0;

    // Root
    MctsNode& r = tree[0];
    r = MctsNode{};
    r.move = Move(Move::NO_MOVE);

    std::vector<std::uint32_t> path;
    std::vector<Move> pathMoves;
    TimePoint lastReport = 0;
    Move lastBest(Move::NO_MOVE);
    rootDepth_ = 1;  // the root expansion always completes (like iteration 1)

    // Expands node idx (position pos_ is at that node, ply = its depth). Returns the value from
    // the view of the side to move at the node, or -1 if the search was stopped.
    auto expand = [&](std::uint32_t idx, int ply, const std::vector<Move>* rootList) -> double {
        MctsNode& n = tree[idx];
        std::vector<Move> moves;
        if (rootList) {
            moves = *rootList;
        } else {
            Movelist legal;
            pos_.legalMoves(legal);
            for (const auto& m : legal) moves.push_back(m);
        }
        if (moves.empty()) {
            n.terminal = true;
            if (pos_.inCheck()) {
                n.proven = -1;
                n.provenDist = 0;
                return 0.0;
            }
            return toProb(drawValue());  // stalemate
        }
        if (used + moves.size() > tree.size()) {
            // Pool full: evaluate only.
            const int v = qsearch<true>(-VALUE_INF, VALUE_INF, ply, 0);
            return stopped() ? -1.0 : toProb(v);
        }
        const std::uint32_t first = used;
        double best = 0.0;
        int bestWinDist = -1;
        for (std::size_t i = 0; i < moves.size(); ++i) {
            MctsNode c{};
            c.move = moves[i];
            pos_.makeMove(moves[i]);
            double v;  // from the view of the side that made the move
            if (!pos_.hasLegalMove()) {
                c.terminal = true;
                if (pos_.inCheck()) {
                    c.proven = -1;  // the side to move in the child is mated
                    c.provenDist = 0;
                    v = 1.0;
                    if (bestWinDist < 0) bestWinDist = 1;
                } else {
                    v = 1.0 - toProb(drawValue());  // stalemate
                }
            } else if (pos_.isSearchRepetition(ply + 1) || pos_.isInsufficientMaterial() || pos_.halfmoveClock() >= 100) {
                c.terminal = true;
                v = 1.0 - toProb(drawValue());
            } else {
                currentMove_[ply] = moves[i];
                v = 1.0 - toProb(qsearch<true>(-VALUE_INF, VALUE_INF, ply + 1, 0));
            }
            pos_.unmakeMove(moves[i]);
            if (stopped()) return -1.0;
            c.visits = 1;
            c.valueSum = v;
            tree[first + i] = c;
            best = std::max(best, v);
        }
        used += static_cast<std::uint32_t>(moves.size());
        n.firstChild = first;
        n.numChildren = static_cast<std::uint16_t>(moves.size());
        n.expanded = true;
        if (bestWinDist > 0) {
            n.proven = 1;
            n.provenDist = static_cast<std::int16_t>(bestWinDist);
        }
        return best;
    };

    // Updates the proven state of node idx from its children.
    auto prove = [&](std::uint32_t idx) {
        MctsNode& n = tree[idx];
        if (!n.expanded || n.proven != 0) return;
        int winDist = -1, lossDist = -1;
        bool allLose = true;
        for (std::uint32_t c = n.firstChild; c < n.firstChild + n.numChildren; ++c) {
            const MctsNode& ch = tree[c];
            if (ch.proven < 0) {
                const int d = ch.provenDist + 1;
                if (winDist < 0 || d < winDist) winDist = d;
            }
            if (ch.proven > 0) lossDist = std::max(lossDist, ch.provenDist + 1);
            else allLose = false;
        }
        if (winDist > 0) {
            n.proven = 1;
            n.provenDist = static_cast<std::int16_t>(winDist);
        } else if (allLose && lossDist > 0) {
            n.proven = -1;
            n.provenDist = static_cast<std::int16_t>(lossDist);
        }
    };

    bool bestLineFinal = false;  // the main line ends in a terminal or proven position
    auto pvOf = [&](std::uint32_t idx, bool* final) {
        std::vector<Move> pv;
        while (idx != NO_NODE && pv.size() < static_cast<std::size_t>(MAX_PLY)) {
            pv.push_back(tree[idx].move);
            const MctsNode& n = tree[idx];
            if (final) *final = n.terminal || n.proven != 0;
            if (!n.expanded || n.numChildren == 0) break;
            std::uint32_t bestC = NO_NODE;
            for (std::uint32_t c = n.firstChild; c < n.firstChild + n.numChildren; ++c) {
                if (tree[c].proven < 0) {  // a mating move
                    if (bestC == NO_NODE || tree[bestC].proven >= 0 || tree[c].provenDist < tree[bestC].provenDist) bestC = c;
                } else if (bestC == NO_NODE || (tree[bestC].proven >= 0 && tree[c].visits > tree[bestC].visits)) {
                    bestC = c;
                }
            }
            idx = bestC;
        }
        return pv;
    };

    // Fills rootMoves from the root children (best first) and reports them.
    auto publish = [&](bool report, bool force = false) {
        const MctsNode& root = tree[0];
        if (!root.expanded || root.numChildren == 0) return;
        std::vector<RootMove> rms;
        for (std::uint32_t c = root.firstChild; c < root.firstChild + root.numChildren; ++c) {
            const MctsNode& ch = tree[c];
            RootMove rm(ch.move);
            if (ch.proven < 0) rm.score = VALUE_MATE - (ch.provenDist + 1);
            else if (ch.proven > 0) rm.score = -VALUE_MATE + (ch.provenDist + 1);
            else rm.score = toCp(ch.valueSum / std::max<std::uint32_t>(1, ch.visits));
            rm.previousScore = static_cast<int>(std::min<std::uint32_t>(ch.visits, 0x7FFFFFFF));  // sort key
            rm.pv = pvOf(c, nullptr);
            rm.seldepth = maxTreeDepth;
            rms.push_back(std::move(rm));
        }
        std::stable_sort(rms.begin(), rms.end(), [](const RootMove& a, const RootMove& b) {
            const bool am = a.score >= VALUE_MATE_IN_MAX_PLY, bm = b.score >= VALUE_MATE_IN_MAX_PLY;
            if (am != bm) return am;
            if (am) return a.score > b.score;
            const bool al = a.score <= -VALUE_MATE_IN_MAX_PLY, bl = b.score <= -VALUE_MATE_IN_MAX_PLY;
            if (al != bl) return bl;
            return a.previousScore > b.previousScore;
        });
        for (std::uint32_t c = root.firstChild; c < root.firstChild + root.numChildren; ++c)
            if (tree[c].move == rms[0].move) pvOf(c, &bestLineFinal);
        for (auto& rm : rms) rm.previousScore = rm.score;
        rootMoves = std::move(rms);
        completedDepth = std::max(1, static_cast<int>(rootMoves[0].pv.size()));
        if (report) {
            pvIdx_ = std::min<int>(mgr_.settings.multiPV, static_cast<int>(rootMoves.size())) - 1;
            reportPv(completedDepth, -VALUE_INF, VALUE_INF, -1, force);
        }
    };

    const std::vector<Move> rootList = [&] {
        std::vector<Move> v;
        for (const auto& rm : rootMoves) v.push_back(rm.move);
        return v;
    }();
    if (expand(0, 0, &rootList) < 0.0) return;
    tree[0].visits = tree[0].numChildren;
    rootDepth_ = 2;  // from now on stop/time ends the search at once
    prove(0);

    const auto& lim = mgr_.limits;
    const int depthLimit = lim.depth ? lim.depth : mgr_.settings.maxDepth;
    while (!stopped()) {
        if (tree[0].proven != 0) break;
        // Every iteration counts as a node, so that node and time limits also end searches
        // whose tree consists of terminal positions only (no quiescence search runs).
        addNode();
        checkTime();
        // Selection
        path.clear();
        pathMoves.clear();
        std::uint32_t idx = 0;
        path.push_back(0);
        int ply = 0;
        while (tree[idx].expanded && !tree[idx].terminal && tree[idx].proven == 0 && ply < MAX_PLY - 16) {
            const MctsNode& n = tree[idx];
            const double logN = std::log(static_cast<double>(std::max<std::uint32_t>(1, n.visits)));
            std::uint32_t pick = NO_NODE;
            double bestU = -1e9;
            for (std::uint32_t c = n.firstChild; c < n.firstChild + n.numChildren; ++c) {
                const MctsNode& ch = tree[c];
                if (ch.proven > 0) continue;  // the opponent wins after this move
                const double q = ch.valueSum / std::max<std::uint32_t>(1, ch.visits);
                const double u = q + explore * std::sqrt(logN / std::max<std::uint32_t>(1, ch.visits));
                if (u > bestU) bestU = u, pick = c;
            }
            if (pick == NO_NODE) break;  // all moves lose: proven, handled by prove()
            pos_.makeMove(tree[pick].move);
            currentMove_[ply] = tree[pick].move;
            pathMoves.push_back(tree[pick].move);
            path.push_back(pick);
            idx = pick;
            ++ply;
        }
        maxTreeDepth = std::max(maxTreeDepth, ply);

        // Evaluation / expansion (value from the view of the side to move at the leaf)
        MctsNode& leaf = tree[idx];
        double v;
        if (leaf.proven != 0) v = leaf.proven > 0 ? 1.0 : 0.0;
        else if (leaf.terminal) v = toProb(drawValue());
        else if (ply > 0 && (pos_.isSearchRepetition(ply) || pos_.isInsufficientMaterial() ||
                             (pos_.halfmoveClock() >= 100 && pos_.hasLegalMove()))) {
            leaf.terminal = true;
            v = toProb(drawValue());
        } else {
            v = expand(idx, ply, nullptr);
        }
        for (auto it = pathMoves.rbegin(); it != pathMoves.rend(); ++it) pos_.unmakeMove(*it);
        if (v < 0.0) break;  // stopped during the expansion: discard

        // Backpropagation
        for (std::size_t i = path.size(); i-- > 0;) {
            MctsNode& n = tree[path[i]];
            n.visits += 1;
            n.valueSum += 1.0 - v;  // view of the side that made n.move
            prove(path[i]);
            v = 1.0 - v;
        }

        // Limits
        // A main line that ends in a terminal or proven position cannot get longer.
        if (depthLimit && (completedDepth >= depthLimit || bestLineFinal)) break;
        const TimePoint el = mgr_.elapsed();
        if (el - lastReport >= 1000 || lastBest == Move::NO_MOVE) {
            publish(id_ == 0);
            lastReport = el;
            lastBest = rootMoves[0].move;
        } else if ((tree[0].visits & 255) == 0) {
            publish(false);
        }
        const bool timed = mgr_.timeLimits.fromClock && !mgr_.ponderMode.load() && !lim.infinite;
        if (timed && (rootMoves.size() == 1 || mgr_.tmElapsed() >= mgr_.timeLimits.optimum)) break;
    }
    publish(id_ == 0, true);  // the final line ignores Minimal Reporting (FR-104)
}

}  // namespace sice
