// SiCE – layer 4: mate solver for "go mate n" (FR-165, SPEC EXT-83).
//
// Depth-first proof-number search (df-pn, Nagai) on the tree of legal moves with a fixed number
// of plies. The table key contains the remaining plies, so no position can follow itself: the
// search space has no cycles, and the results are exact without special care for repetitions.
// (A repeated position with fewer plies left is only a detour: whoever mates from there could
// have done so before.) Only positions that occurred twice before the search count as draws, and
// the halfmove clock is part of the key where the 50-move rule can matter.
//
// The effort to refute all moves of a node is the sum of its children for the defender (the proof
// number). For the attacker (the disproof number) it is only the largest child plus the number of
// the other open ones: many move orders lead to the same positions, which a sum would count twice.
#include "matesolver.h"

#include <algorithm>
#include <cstdlib>

namespace sice {

namespace {

std::uint64_t mix(std::uint64_t x) {
    x += 0x9E3779B97F4A7C15ULL;
    x = (x ^ (x >> 30)) * 0xBF58476D1CE4E5B9ULL;
    x = (x ^ (x >> 27)) * 0x94D049BB133111EBULL;
    return x ^ (x >> 31);
}

}  // namespace

MateSolver::MateSolver(const Position& root, std::vector<Move> rootMoves, int fiftyPlies, std::size_t hashMb,
                       std::function<bool()> tick)
    : board_(root.board()), rootMoves_(std::move(rootMoves)), rootSalt_(mix(1)), fifty_(fiftyPlies),
      tick_(std::move(tick)), table_(nullptr, std::free) {
    std::vector<Key> keys = root.earlierKeys();
    keys.push_back(root.key());
    std::sort(keys.begin(), keys.end());
    for (std::size_t i = 1; i < keys.size(); ++i)
        if (keys[i] == keys[i - 1] && (twice_.empty() || twice_.back() != keys[i])) twice_.push_back(keys[i]);
    // calloc: the system hands out zeroed pages on first use, so a large table costs no time.
    for (std::size_t mb = std::max<std::size_t>(1, hashMb); mb > 0 && !table_; mb /= 2) {
        buckets_ = mb * 1024 * 1024 / (sizeof(Entry) * BUCKET);
        table_.reset(static_cast<Entry*>(std::calloc(buckets_ * BUCKET, sizeof(Entry))));
    }
    if (!table_) buckets_ = 0;  // works without a table, only slower
}

void MateSolver::exclude(Move m) {
    rootMoves_.erase(std::remove(rootMoves_.begin(), rootMoves_.end(), m), rootMoves_.end());
    rootSalt_ = mix(rootSalt_ ^ m.move());
}

void MateSolver::node() {
    ++nodes_;
    if (tick_()) aborted_ = true;
    if (aborted_ || nodes_ >= nodeEnd_) halt_ = true;
}

std::uint64_t MateSolver::nodeKey(int ply, int rest) const {
    std::uint64_t k = board_.hash() ^ mix(static_cast<std::uint64_t>(rest) + 1000);
    const int clock = static_cast<int>(board_.halfMoveClock());
    if (clock + rest >= fifty_) k ^= mix(static_cast<std::uint64_t>(clock) + 2000);
    return ply == 0 ? k ^ rootSalt_ : k;
}

bool MateSolver::probe(std::uint64_t key, Value& v) const {
    if (buckets_ == 0) return false;
    const Entry* e = &table_[(key % buckets_) * BUCKET];
    for (int i = 0; i < BUCKET; ++i)
        if (e[i].key == key && (e[i].phi | e[i].delta) != 0) {
            v.phi = e[i].phi;
            v.delta = e[i].delta;
            v.dist = e[i].dist;
            return true;
        }
    return false;
}

void MateSolver::store(std::uint64_t key, const Value& v, std::uint64_t work) {
    if (buckets_ == 0) return;
    Entry* e = &table_[(key % buckets_) * BUCKET];
    Entry* slot = e;
    for (int i = 0; i < BUCKET; ++i) {
        if (e[i].key == key || (e[i].phi | e[i].delta) == 0) {
            slot = &e[i];
            break;
        }
        if (e[i].work < slot->work) slot = &e[i];
    }
    if (slot->key == key) work += slot->work;
    slot->key = key;
    slot->phi = v.phi;
    slot->delta = v.delta;
    slot->dist = v.dist;
    slot->work = static_cast<std::uint32_t>(std::min<std::uint64_t>(work, 0xFFFFFFFFu));
}

bool MateSolver::drawn() const {
    return static_cast<int>(board_.halfMoveClock()) >= fifty_ || board_.isInsufficientMaterial() ||
           (!twice_.empty() && std::binary_search(twice_.begin(), twice_.end(), board_.hash()));
}

bool MateSolver::mateInOne() {
    Movelist moves;
    chess::movegen::legalmoves(moves, board_);
    for (const Move m : moves) {
        if (board_.givesCheck(m) == chess::CheckType::NO_CHECK) continue;
        node();
        board_.makeMove(m);
        const bool mate = !chess::movegen::anylegalmoves(board_);
        board_.unmakeMove(m);
        if (mate) return true;
    }
    return false;
}

// First value of the position on the board, which was reached with a move from ply - 1.
MateSolver::Value MateSolver::evaluateChild(int ply, int rest) {
    const Value reached{0, INF, 0}, missed{INF, 0, 0};
    if (attacker(ply)) {
        if (drawn()) return missed;
        if (rest == 1) return mateInOne() ? Value{0, INF, 1} : missed;
        return chess::movegen::anylegalmoves(board_) ? Value{1, 1, 0} : missed;
    }
    Movelist replies;
    chess::movegen::legalmoves(replies, board_);
    const bool check = board_.inCheck();
    if (replies.empty()) return check ? missed : reached;  // mate or stalemate
    if (rest == 0 || drawn()) return reached;
    // The fewer replies, the nearer the mate.
    return Value{1, static_cast<std::uint32_t>(replies.size()), 0};
}

// Fills stack_[ply] with the moves of the position on the board and their values.
void MateSolver::expand(int ply, int rest) {
    auto& children = stack_[ply];
    children.clear();
    Movelist moves;
    if (ply == 0) {
        for (const Move m : rootMoves_) moves.add(m);
    } else {
        chess::movegen::legalmoves(moves, board_);
    }
    for (const Move m : moves) {
        if (rest == 1 && board_.givesCheck(m) == chess::CheckType::NO_CHECK) continue;
        board_.makeMove(m);
        Child c{m, {}};
        const std::uint64_t key = nodeKey(ply + 1, rest - 1);
        if (!probe(key, c.v)) {
            node();
            c.v = evaluateChild(ply + 1, rest - 1);
            if (rest > 1) store(key, c.v, 1);
        }
        board_.unmakeMove(m);
        children.push_back(c);
        if (c.v.delta == 0) break;  // this move decides the node
    }
}

MateSolver::Value MateSolver::search(int ply, int rest, std::uint32_t thPhi, std::uint32_t thDelta) {
    const std::uint64_t key = nodeKey(ply, rest);
    const std::uint64_t before = nodes_;
    expand(ply, rest);
    Value v;
    while (true) {
        auto& children = stack_[ply];
        std::uint32_t best = INF, second = INF, largest = 0, sum = 0, open = 0;
        std::size_t pick = 0;
        int lost = 0;  // longest mate among the refuted moves
        bool won = false;
        for (std::size_t i = 0; i < children.size(); ++i) {
            const Value& c = children[i].v;
            if (c.delta < best || (c.delta == best && best < INF && c.phi < children[pick].v.phi)) {
                second = best;
                best = c.delta;
                pick = i;
            } else {
                second = std::min(second, c.delta);
            }
            if (c.delta == 0) won = true;
            if (c.phi != 0) ++open, largest = std::max(largest, c.phi), sum = std::min(INF - 1, sum + c.phi);
            lost = std::max<int>(lost, c.dist);
        }
        v = Value{best, 0, 0};
        if (won) {
            v = Value{0, INF, 0};
            if (attacker(ply)) v.dist = static_cast<std::uint16_t>(children[pick].v.dist + 1);
        } else if (open == 0) {
            v = Value{INF, 0, 0};
            if (!attacker(ply)) v.dist = static_cast<std::uint16_t>(lost + 1);
        } else {
            v.delta = attacker(ply) ? std::min(INF - 1, largest + (open - 1)) : sum;
        }
        if (v.phi >= thPhi || v.delta >= thDelta || v.phi == 0 || v.delta == 0 || halt_) break;

        const std::uint32_t childPhi = thDelta >= INF    ? INF
                                       : attacker(ply) ? thDelta - (open - 1)
                                                       : thDelta - (sum - children[pick].v.phi);
        const std::uint32_t childDelta =
            std::min(thPhi, second >= INF ? INF : static_cast<std::uint32_t>(second + 1 + second / 4));
        const Move m = children[pick].move;
        board_.makeMove(m);
        const Value c = search(ply + 1, rest - 1, childPhi, childDelta);
        board_.unmakeMove(m);
        stack_[ply][pick].v = c;
    }
    store(key, v, nodes_ - before);
    return v;
}

// The solution from the root, defended as long as possible. Positions that the table has lost
// are proven again.
std::vector<Move> MateSolver::line(int rest) {
    std::vector<Move> pv;
    for (int ply = 0; rest > 0 && !aborted_; ++ply, --rest) {
        expand(ply, rest);
        std::vector<Child> children = stack_[ply];
        std::size_t pick = children.size();
        for (std::size_t i = 0; i < children.size() && !aborted_; ++i) {
            Child& c = children[i];
            const bool proven = attacker(ply) ? c.v.delta == 0 : c.v.phi == 0;
            if (!proven && !attacker(ply)) {
                board_.makeMove(c.move);
                c.v = search(ply + 1, rest - 1, INF, INF);
                board_.unmakeMove(c.move);
            }
            if (attacker(ply) ? c.v.delta != 0 : c.v.phi != 0) continue;
            if (pick == children.size() || (!attacker(ply) && c.v.dist > children[pick].v.dist)) pick = i;
        }
        if (pick == children.size() && attacker(ply) && !aborted_) {
            search(ply, rest, INF, INF);
            for (std::size_t i = 0; i < stack_[ply].size(); ++i)
                if (stack_[ply][i].v.delta == 0) children = {stack_[ply][i]}, pick = 0;
        }
        if (pick >= children.size()) break;
        pv.push_back(children[pick].move);
        board_.makeMove(children[pick].move);
    }
    for (std::size_t i = pv.size(); i-- > 0;) board_.unmakeMove(pv[i]);
    return pv;
}

MateSolver::Result MateSolver::solve(int plies, std::uint64_t budget) {
    Result r;
    if (static_cast<int>(stack_.size()) < plies + 1) stack_.resize(static_cast<std::size_t>(plies) + 1);
    halt_ = aborted_;
    nodeEnd_ = nodes_ + budget;
    const Value v = search(0, plies, INF, INF);
    if (v.delta == 0) {
        r.status = Status::NoMate;
    } else if (v.phi == 0) {
        r.status = Status::Mate;
        r.plies = v.dist;
        // The proof stands; the line is short work, so the budget does not cut it.
        for (const Child& c : stack_[0])
            if (c.v.delta == 0) r.pv = {c.move};
        halt_ = aborted_;
        nodeEnd_ = ~std::uint64_t{0};
        const std::vector<Move> full = line(plies);
        if (full.size() > r.pv.size()) r.pv = full;
    }
    return r;
}

}  // namespace sice
