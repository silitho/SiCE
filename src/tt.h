// SiCE – layer 4: shared, lock-free transposition table for all Lazy SMP threads.
// Lockless hashing (Hyatt/Mann): each entry stores key ^ data next to data, so a torn
// write by another thread is detected as a key mismatch and simply treated as a miss.
#pragma once

#include <atomic>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <string>
#if defined(_MSC_VER) && !defined(__clang__)
#include <intrin.h>
#endif

#include "position.h"

namespace sice {

enum Bound : std::uint8_t { BOUND_NONE = 0, BOUND_UPPER = 1, BOUND_LOWER = 2, BOUND_EXACT = 3 };

struct TTData {
    Move move{Move::NO_MOVE};
    int score = 0;
    int eval = 0;
    int depth = 0;
    Bound bound = BOUND_NONE;
    bool pv = false;  // position was on a principal variation (ttPv, FR-93)
};

class TranspositionTable {
   public:
    TranspositionTable();
    ~TranspositionTable();
    TranspositionTable(const TranspositionTable&) = delete;
    TranspositionTable& operator=(const TranspositionTable&) = delete;
    // Resizes to `mb` megabytes and clears. Not thread-safe (call only while no search runs).
    void resize(std::size_t mb);
    // Clears the table with `threads` threads (each bound to its NUMA node, FR-107), so that
    // the memory is spread over the nodes of the threads that use it.
    void clear(int threads = 0);
    // FR-107: large pages for the next resize/load; threads used by clear() when 0 is passed.
    void setLargePages(bool on) { largePages_ = on; }
    bool usingLargePages() const { return usedLarge_; }
    void setClearThreads(int n) { clearThreads_ = n < 1 ? 1 : n; }
    void newSearch() { generation_ = static_cast<std::uint8_t>((generation_ + 1) & 0x1F); }

    bool probe(Key key, TTData& out) const;
    void store(Key key, Move move, int score, int eval, int depth, Bound bound, bool pv = false);
    void prefetch(Key key) const;
    // Permille of used entries of the current generation (sampled), for "info hashfull".
    int hashfull() const;
    std::size_t sizeMb() const { return count_ * sizeof(Bucket) / (1024 * 1024); }

    // Persistent hash (FR-99): writes / reads the whole table. Not thread-safe (only while no
    // search runs). load() takes the size from the file. On failure err says why.
    bool save(const std::string& path, std::string& err) const;
    bool load(const std::string& path, std::string& err);

   private:
    struct Entry {
        std::atomic<std::uint64_t> check;  // key ^ data
        std::atomic<std::uint64_t> data;
    };
    // ME-184: 8 entries per bucket (two cache lines, prefetched together) instead of 4 (one line).
    static constexpr bool LargeBuckets = false;  // off: -7 +- 27 Elo
    static constexpr int BucketSize = LargeBuckets ? 8 : 4;
    struct alignas(16 * BucketSize) Bucket {
        Entry e[BucketSize];
    };

    // Bits: move 0-15, score 16-31, eval 32-47, depth 48-55, bound 56-57, generation 58-62, pv 63.
    static std::uint64_t pack(Move move, int score, int eval, int depth, Bound bound, std::uint8_t gen, bool pv);
    Bucket& bucket(Key key) const { return buckets_[mulHi(key, count_)]; }
    static std::size_t mulHi(std::uint64_t a, std::uint64_t b) {
#if defined(_MSC_VER) && !defined(__clang__)
        return static_cast<std::size_t>(__umulh(a, b));
#else
        return static_cast<std::size_t>((static_cast<unsigned __int128>(a) * b) >> 64);
#endif
    }

    // Memory from sysmem::allocate (large pages where available, FR-107).
    Bucket* allocBuckets(std::size_t count, bool& large) const;
    void freeBuckets();
    Bucket* buckets_ = nullptr;
    bool largePages_ = true;
    bool usedLarge_ = false;
    int clearThreads_ = 1;
    std::size_t count_ = 0;
    std::uint8_t generation_ = 0;
};

extern TranspositionTable TT;

}  // namespace sice
