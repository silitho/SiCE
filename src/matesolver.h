// SiCE – layer 4: mate solver for "go mate n" (FR-165, SPEC EXT-83), a proof-number search.
#pragma once

#include <cstddef>
#include <cstdint>
#include <functional>
#include <memory>
#include <vector>

#include "position.h"

namespace sice {

// Searches forced mates of the side to move within a fixed number of plies. Every result is
// proven: a mate against all defences, or that there is none within the limit.
class MateSolver {
   public:
    enum class Status { Unknown, Mate, NoMate };
    struct Result {
        Status status = Status::Unknown;
        int plies = 0;         // Mate: length of the solution (odd)
        std::vector<Move> pv;  // Mate: the solution with the longest defence
    };

    // tick is called once per node and returns true if the search has to stop. fiftyPlies is the
    // number of reversible plies that make a draw. The table uses at most hashMb megabytes.
    MateSolver(const Position& root, std::vector<Move> rootMoves, int fiftyPlies, std::size_t hashMb,
               std::function<bool()> tick);

    // Searches a mate in at most `plies` (odd) plies with about `budget` nodes. Unknown if the
    // budget is used up or tick stopped the search; a later call with the same plies goes on
    // where this one ended, as far as the table still holds it.
    Result solve(int plies, std::uint64_t budget);
    // Leaves a root move out of the following searches (for further solutions).
    void exclude(Move m);
    bool aborted() const { return aborted_; }

   private:
    // Proof and disproof number from the view of the side to move: phi 0 = it reaches its goal
    // (attacker: mate, defender: no mate within the limit), delta 0 = it does not.
    struct Value {
        std::uint32_t phi = 1, delta = 1;
        std::uint16_t dist = 0;  // plies to mate if the mate is proven
    };
    struct Child {
        Move move;
        Value v;
    };
    struct Entry {
        std::uint64_t key = 0;
        std::uint32_t phi = 0, delta = 0;  // both 0 = empty
        std::uint32_t work = 0;            // nodes searched below, for the replacement
        std::uint16_t dist = 0;
        std::uint16_t pad = 0;
    };
    static constexpr std::uint32_t INF = 1u << 30;
    static constexpr int BUCKET = 4;

    Value search(int ply, int rest, std::uint32_t thPhi, std::uint32_t thDelta);
    void expand(int ply, int rest);
    Value evaluateChild(int ply, int rest);
    bool mateInOne();
    bool drawn() const;
    std::uint64_t nodeKey(int ply, int rest) const;
    bool probe(std::uint64_t key, Value& v) const;
    void store(std::uint64_t key, const Value& v, std::uint64_t work);
    void node();
    std::vector<Move> line(int rest);

    static bool attacker(int ply) { return (ply & 1) == 0; }

    chess::Board board_;
    std::vector<Move> rootMoves_;
    std::uint64_t rootSalt_ = 0;
    int fifty_;
    std::vector<Key> twice_;  // positions that already occurred twice: the next time is a draw
    std::function<bool()> tick_;
    std::vector<std::vector<Child>> stack_;
    std::unique_ptr<Entry[], void (*)(void*)> table_;
    std::size_t buckets_ = 0;
    std::uint64_t nodes_ = 0;
    std::uint64_t nodeEnd_ = 0;
    bool aborted_ = false;
    bool halt_ = false;  // aborted or budget used up
};

}  // namespace sice
