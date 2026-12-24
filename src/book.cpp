// SiCE – tools: Polyglot opening book reader.
#include "book.h"

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <random>
#include <system_error>

#include "profile_parser.h"

namespace fs = std::filesystem;

namespace sice {

namespace {

constexpr std::size_t ENTRY_SIZE = 16;  // key u64, move u16, weight u16, learn u32 (big-endian)

std::uint64_t readBE(const unsigned char* p, int n) {
    std::uint64_t v = 0;
    for (int i = 0; i < n; ++i) v = (v << 8) | p[i];
    return v;
}

bool isFile(const fs::path& p) {
    std::error_code ec;
    return fs::is_regular_file(p, ec);
}

// Polyglot move: to file 0-2, to row 3-5, from file 6-8, from row 9-11, promotion 12-14
// (1 N, 2 B, 3 R, 4 Q). Castling is "king takes own rook" (e1h1), as chess-library stores it.
Move decode(const Position& pos, unsigned raw) {
    const int toSq = static_cast<int>(raw & 63);
    const int fromSq = static_cast<int>((raw >> 6) & 63);
    const int promo = static_cast<int>((raw >> 12) & 7);
    Movelist moves;
    pos.legalMoves(moves);
    for (const Move m : moves) {
        if (m.from().index() != fromSq || m.to().index() != toSq) continue;
        const bool isPromo = m.typeOf() == Move::PROMOTION;
        if (isPromo != (promo != 0)) continue;
        if (isPromo) {
            static const PieceType::underlying pt[5] = {PieceType::NONE, PieceType::KNIGHT, PieceType::BISHOP,
                                                        PieceType::ROOK, PieceType::QUEEN};
            if (m.promotionType() != PieceType(pt[promo])) continue;
        }
        return m;
    }
    return Move(Move::NO_MOVE);
}

// BOK-09: a Polyglot book consists of whole entries sorted by key. The order is checked on up to
// ORDER_SAMPLES evenly spaced entries, so that huge books open without delay.
BookStatus checkBook(std::ifstream& in) {
    constexpr std::int64_t ORDER_SAMPLES = 1024;
    constexpr std::int64_t entrySize = static_cast<std::int64_t>(ENTRY_SIZE);
    in.seekg(0, std::ios::end);
    const std::int64_t size = static_cast<std::int64_t>(in.tellg());
    if (size < 0) return BookStatus::NotFound;
    if (size == 0) return BookStatus::Empty;
    if (size % entrySize != 0) return BookStatus::Damaged;
    const std::int64_t count = size / entrySize;
    const std::int64_t samples = std::min(count, ORDER_SAMPLES);
    std::uint64_t previous = 0;
    for (std::int64_t i = 0; i < samples; ++i) {
        const std::int64_t index = samples > 1 ? i * (count - 1) / (samples - 1) : 0;
        unsigned char buf[8];
        in.seekg(index * entrySize);
        in.read(reinterpret_cast<char*>(buf), sizeof buf);
        if (!in) return BookStatus::NotFound;
        const std::uint64_t key = readBE(buf, 8);
        if (key < previous) return BookStatus::Damaged;
        previous = key;
    }
    return BookStatus::Ok;
}

}  // namespace

std::string findBook(const std::string& name) {
    if (name.empty()) return {};
    const fs::path p(name);
    if (isFile(p)) return p.string();
    if (p.is_relative()) {
        const std::string dir = executableDir();
        if (!dir.empty()) {
            for (const fs::path& q : {fs::path(dir) / "books" / p, fs::path(dir) / p})
                if (isFile(q)) return q.string();
        }
    }
    return {};
}

BookStatus PolyglotBook::open(const std::string& name) {
    path_.clear();
    if (name.empty()) return BookStatus::Ok;
    const std::string p = findBook(name);
    if (p.empty()) return BookStatus::NotFound;
    std::ifstream in(p, std::ios::binary);
    if (!in) return BookStatus::NotFound;
    const BookStatus status = checkBook(in);
    if (status == BookStatus::Ok) path_ = p;
    return status;
}

std::vector<PolyglotBook::Entry> PolyglotBook::probe(const Position& pos) const {
    std::vector<Entry> result;
    if (path_.empty()) return result;
    std::ifstream in(path_, std::ios::binary);
    if (!in) return result;
    in.seekg(0, std::ios::end);
    const std::int64_t count = static_cast<std::int64_t>(in.tellg()) / static_cast<std::int64_t>(ENTRY_SIZE);
    const std::uint64_t key = pos.polyglotKey();
    unsigned char buf[ENTRY_SIZE];
    auto readAt = [&](std::int64_t i) {
        in.seekg(i * static_cast<std::int64_t>(ENTRY_SIZE));
        in.read(reinterpret_cast<char*>(buf), ENTRY_SIZE);
        return static_cast<bool>(in);
    };
    // Binary search for the first entry with this key (entries are sorted by key).
    std::int64_t lo = 0, hi = count;
    while (lo < hi) {
        const std::int64_t mid = lo + (hi - lo) / 2;
        if (!readAt(mid)) return result;
        if (readBE(buf, 8) < key) lo = mid + 1;
        else hi = mid;
    }
    for (std::int64_t i = lo; i < count; ++i) {
        if (!readAt(i) || readBE(buf, 8) != key) break;
        const Move m = decode(pos, static_cast<unsigned>(readBE(buf + 8, 2)));
        const int w = static_cast<int>(readBE(buf + 10, 2));
        if (m != Move::NO_MOVE) result.push_back({m, w});
    }
    return result;
}

long long totalWeight(const std::vector<PolyglotBook::Entry>& entries) {
    long long total = 0;
    for (const auto& e : entries) total += e.weight;
    return total;
}

int weightPercent(int weight, long long total) {
    return total > 0 ? static_cast<int>((weight * 100LL + total / 2) / total) : 0;
}

Move chooseBookMove(const std::vector<PolyglotBook::Entry>& entries, int filterPercent, bool bestMove,
                    std::uint64_t seed) {
    const long long total = totalWeight(entries);
    std::vector<PolyglotBook::Entry> kept;
    for (const auto& e : entries)
        if (static_cast<long long>(e.weight) * 100 >= total * filterPercent && (e.weight > 0 || total == 0))
            kept.push_back(e);
    if (kept.empty()) return Move(Move::NO_MOVE);
    if (bestMove) {
        const PolyglotBook::Entry* best = &kept[0];
        for (const auto& e : kept)
            if (e.weight > best->weight) best = &e;
        return best->move;
    }
    long long sum = 0;
    for (const auto& e : kept) sum += e.weight;
    if (sum <= 0) return kept[0].move;
    std::mt19937_64 rng(seed);
    long long r = static_cast<long long>(rng() % static_cast<std::uint64_t>(sum));
    for (const auto& e : kept) {
        r -= e.weight;
        if (r < 0) return e.move;
    }
    return kept.back().move;
}

}  // namespace sice
