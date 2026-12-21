// SiCE – layer 4: lock-free transposition table.
#include "tt.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <new>
#include <thread>
#include <vector>

#include "sysmem.h"

namespace sice {

TranspositionTable TT;

// Data layout (64 bit): move 16 | score 16 | eval 16 | depth 8 | bound 2 | generation 5 | pv 1
std::uint64_t TranspositionTable::pack(Move move, int score, int eval, int depth, Bound bound, std::uint8_t gen, bool pv) {
    return static_cast<std::uint64_t>(move.move()) | (static_cast<std::uint64_t>(static_cast<std::uint16_t>(score)) << 16) |
           (static_cast<std::uint64_t>(static_cast<std::uint16_t>(eval)) << 32) |
           (static_cast<std::uint64_t>(static_cast<std::uint8_t>(depth)) << 48) |
           (static_cast<std::uint64_t>(bound) << 56) | (static_cast<std::uint64_t>(gen & 0x1F) << 58) |
           (static_cast<std::uint64_t>(pv ? 1 : 0) << 63);
}

TranspositionTable::TranspositionTable() { resize(16); }

TranspositionTable::~TranspositionTable() { freeBuckets(); }

TranspositionTable::Bucket* TranspositionTable::allocBuckets(std::size_t count, bool& large) const {
    void* mem = sysmem::allocate(count * sizeof(Bucket), largePages_, &large);
    if (!mem) throw std::bad_alloc();
    Bucket* b = static_cast<Bucket*>(mem);
    for (std::size_t i = 0; i < count; ++i) new (&b[i]) Bucket;
    return b;
}

void TranspositionTable::freeBuckets() {
    // Bucket and its atomics are trivially destructible: no destructor calls needed.
    sysmem::release(buckets_, count_ * sizeof(Bucket));
    buckets_ = nullptr;
}

namespace {
// File layout (FR-99): magic, version, bucket size, bucket count, generation, then the entries
// as pairs of 64-bit words (check, data) in native byte order. A file from a machine with a
// different byte order or entry layout is rejected by the header check.
constexpr char kMagic[8] = {'S', 'I', 'C', 'E', 'H', 'S', 'H', '1'};
constexpr std::uint32_t kVersion = 1;
constexpr std::uint64_t kOrderMark = 0x0102030405060708ULL;
struct FileHeader {
    char magic[8];
    std::uint32_t version;
    std::uint32_t bucketBytes;
    std::uint64_t orderMark;
    std::uint64_t count;
    std::uint64_t generation;
};
}  // namespace

bool TranspositionTable::save(const std::string& path, std::string& err) const {
    std::FILE* f = std::fopen(path.c_str(), "wb");
    if (!f) {
        err = "cannot write " + path;
        return false;
    }
    FileHeader h{};
    std::memcpy(h.magic, kMagic, sizeof kMagic);
    h.version = kVersion;
    h.bucketBytes = static_cast<std::uint32_t>(sizeof(Bucket));
    h.orderMark = kOrderMark;
    h.count = count_;
    h.generation = generation_;
    bool ok = std::fwrite(&h, sizeof h, 1, f) == 1;
    std::vector<std::uint64_t> buf;
    constexpr std::size_t chunk = 4096;  // buckets per write
    for (std::size_t i = 0; ok && i < count_; i += chunk) {
        const std::size_t n = std::min(chunk, count_ - i);
        buf.clear();
        for (std::size_t b = i; b < i + n; ++b)
            for (const auto& e : buckets_[b].e) {
                buf.push_back(e.check.load(std::memory_order_relaxed));
                buf.push_back(e.data.load(std::memory_order_relaxed));
            }
        ok = std::fwrite(buf.data(), sizeof(std::uint64_t), buf.size(), f) == buf.size();
    }
    if (std::fclose(f) != 0) ok = false;
    if (!ok) err = "cannot write " + path;
    return ok;
}

bool TranspositionTable::load(const std::string& path, std::string& err) {
    std::FILE* f = std::fopen(path.c_str(), "rb");
    if (!f) {
        err = "cannot read " + path;
        return false;
    }
    FileHeader h{};
    if (std::fread(&h, sizeof h, 1, f) != 1 || std::memcmp(h.magic, kMagic, sizeof kMagic) != 0 ||
        h.version != kVersion || h.bucketBytes != sizeof(Bucket) || h.orderMark != kOrderMark || h.count == 0) {
        std::fclose(f);
        err = "not a SiCE hash file: " + path;
        return false;
    }
    Bucket* nb = nullptr;
    bool large = false;
    try {
        nb = allocBuckets(static_cast<std::size_t>(h.count), large);
    } catch (const std::bad_alloc&) {
        std::fclose(f);
        err = "not enough memory for " + path;
        return false;
    }
    std::vector<std::uint64_t> buf;
    constexpr std::size_t chunk = 4096;
    bool ok = true;
    for (std::size_t i = 0; ok && i < h.count; i += chunk) {
        const std::size_t n = std::min<std::size_t>(chunk, static_cast<std::size_t>(h.count) - i);
        buf.resize(n * BucketSize * 2);
        ok = std::fread(buf.data(), sizeof(std::uint64_t), buf.size(), f) == buf.size();
        std::size_t k = 0;
        for (std::size_t b = i; ok && b < i + n; ++b)
            for (auto& e : nb[b].e) {
                e.check.store(buf[k++], std::memory_order_relaxed);
                e.data.store(buf[k++], std::memory_order_relaxed);
            }
    }
    std::fclose(f);
    if (!ok) {
        sysmem::release(nb, static_cast<std::size_t>(h.count) * sizeof(Bucket));
        err = "hash file is truncated: " + path;
        return false;
    }
    freeBuckets();
    buckets_ = nb;
    usedLarge_ = large;
    count_ = static_cast<std::size_t>(h.count);
    generation_ = static_cast<std::uint8_t>(h.generation & 0x1F);
    return true;
}

void TranspositionTable::resize(std::size_t mb) {
    if (mb < 1) mb = 1;
    const std::size_t n = mb * 1024 * 1024 / sizeof(Bucket);
    bool large = false;
    Bucket* nb = allocBuckets(n, large);  // throws std::bad_alloc; the old table stays then
    freeBuckets();
    buckets_ = nb;
    count_ = n;
    usedLarge_ = large;
    clear();
}

void TranspositionTable::clear(int threads) {
    if (threads <= 0) threads = clearThreads_;
    // Small tables, or one thread: clear here.
    if (threads == 1 || count_ < 1024 * 1024 / sizeof(Bucket)) threads = 1;
    auto clearRange = [this](std::size_t from, std::size_t to) {
        std::memset(static_cast<void*>(buckets_ + from), 0, (to - from) * sizeof(Bucket));
    };
    if (threads == 1) {
        clearRange(0, count_);
    } else {
        std::vector<std::thread> pool;
        const std::size_t per = (count_ + static_cast<std::size_t>(threads) - 1) / static_cast<std::size_t>(threads);
        for (int t = 0; t < threads; ++t) {
            const std::size_t from = std::min(count_, per * static_cast<std::size_t>(t));
            const std::size_t to = std::min(count_, from + per);
            pool.emplace_back([&, t, from, to] {
                sysmem::bindThread(t);
                clearRange(from, to);
            });
        }
        for (auto& th : pool) th.join();
    }
    generation_ = 0;
}

bool TranspositionTable::probe(Key key, TTData& out) const {
    Bucket& b = bucket(key);
    for (auto& e : b.e) {
        const std::uint64_t data = e.data.load(std::memory_order_relaxed);
        const std::uint64_t check = e.check.load(std::memory_order_relaxed);
        if ((check ^ data) == key && data != 0) {
            out.move = Move(static_cast<std::uint16_t>(data & 0xFFFF));
            out.score = static_cast<std::int16_t>((data >> 16) & 0xFFFF);
            out.eval = static_cast<std::int16_t>((data >> 32) & 0xFFFF);
            out.depth = static_cast<std::int8_t>((data >> 48) & 0xFF);
            out.bound = static_cast<Bound>((data >> 56) & 3);
            out.pv = (data >> 63) != 0;
            return true;
        }
    }
    return false;
}

void TranspositionTable::store(Key key, Move move, int score, int eval, int depth, Bound bound, bool pv) {
    Bucket& b = bucket(key);
    Entry* replace = &b.e[0];
    int worst = 1 << 30;
    for (auto& e : b.e) {
        const std::uint64_t data = e.data.load(std::memory_order_relaxed);
        const std::uint64_t check = e.check.load(std::memory_order_relaxed);
        if (data == 0 || (check ^ data) == key) {
            replace = &e;
            // Keep the old move if the new entry has none.
            if (data != 0 && move == Move::NO_MOVE) move = Move(static_cast<std::uint16_t>(data & 0xFFFF));
            // Do not overwrite a deeper exact entry of the same position with a shallow bound.
            if (data != 0 && bound != BOUND_EXACT && static_cast<std::int8_t>((data >> 48) & 0xFF) > depth + 3 &&
                ((data >> 58) & 0x1F) == generation_)
                return;
            break;
        }
        const int edepth = static_cast<std::int8_t>((data >> 48) & 0xFF);
        const int age = (generation_ - static_cast<int>((data >> 58) & 0x1F)) & 0x1F;
        const int value = edepth - 8 * age;
        if (value < worst) {
            worst = value;
            replace = &e;
        }
    }
    if (depth < -1) depth = -1;
    if (depth > 127) depth = 127;
    const std::uint64_t data = pack(move, score, eval, depth, bound, generation_, pv);
    replace->data.store(data, std::memory_order_relaxed);
    replace->check.store(key ^ data, std::memory_order_relaxed);
}

void TranspositionTable::prefetch(Key key) const {
#if defined(__GNUC__) || defined(__clang__)
    const Bucket& b = bucket(key);
    __builtin_prefetch(&b);
    if (sizeof(Bucket) > 64) __builtin_prefetch(reinterpret_cast<const char*>(&b) + 64);
#else
    (void)key;
#endif
}

int TranspositionTable::hashfull() const {
    int used = 0;
    const std::size_t n = count_ < 250 ? count_ : 250;
    for (std::size_t i = 0; i < n; ++i)
        for (auto& e : buckets_[i].e) {
            const std::uint64_t data = e.data.load(std::memory_order_relaxed);
            if (data != 0 && ((data >> 58) & 0x1F) == generation_) ++used;
        }
    return n ? static_cast<int>(used * 1000 / (n * BucketSize)) : 0;
}

}  // namespace sice
