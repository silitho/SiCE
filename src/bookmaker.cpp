// SiCE – tools: Polyglot book builder from PGN games (FR-111, SPEC EXT-24).
#include <algorithm>
#include <cctype>
#include <cstdint>
#include <fstream>
#include <string>
#include <string_view>
#include <unordered_map>
#include <vector>

#include "book.h"
#include "pgnplayer.h"

namespace sice {

namespace {

struct EntryKey {
    std::uint64_t key;
    std::uint16_t move;
    bool operator==(const EntryKey& o) const { return key == o.key && move == o.move; }
};

struct EntryKeyHash {
    std::size_t operator()(const EntryKey& e) const {
        return static_cast<std::size_t>(e.key ^ (static_cast<std::uint64_t>(e.move) * 0x9E3779B97F4A7C15ULL));
    }
};

struct Stats {
    std::uint32_t games = 0;
    std::uint32_t score = 0;  // 2 per win, 1 per draw of the side that played the move
};

// Polyglot move: to 0-5, from 6-11, promotion 12-14 (1 N, 2 B, 3 R, 4 Q). Castling is
// "king takes own rook", which is how chess-library stores it.
std::uint16_t encode(Move m) {
    unsigned v = static_cast<unsigned>(m.to().index()) | (static_cast<unsigned>(m.from().index()) << 6);
    if (m.typeOf() == Move::PROMOTION) {
        const PieceType pt = m.promotionType();
        const unsigned p = pt == PieceType::KNIGHT ? 1 : pt == PieceType::BISHOP ? 2 : pt == PieceType::ROOK ? 3 : 4;
        v |= p << 12;
    }
    return static_cast<std::uint16_t>(v);
}

void writeBE(std::ofstream& out, std::uint64_t v, int n) {
    for (int i = n - 1; i >= 0; --i) out.put(static_cast<char>((v >> (8 * i)) & 0xFF));
}

class BookVisitor : public chess::pgn::Visitor {
   public:
    BookVisitor(const BookMakeSettings& s, std::unordered_map<EntryKey, Stats, EntryKeyHash>& table)
        : s_(s), table_(table) {}

    BookMakeReport report;

    void startPgn() override {
        fen_.clear();
        result_.clear();
        plays_[0] = plays_[1] = s_.player.empty();
        variant960_ = false;
        moves_.clear();
        skip_ = false;
    }
    void header(std::string_view key, std::string_view value) override {
        if (key == "FEN") fen_ = std::string(value);
        else if (key == "Result") result_ = std::string(value);
        else if (key == "White" && !s_.player.empty()) plays_[0] = playerMatches(s_.player, std::string(value));
        else if (key == "Black" && !s_.player.empty()) plays_[1] = playerMatches(s_.player, std::string(value));
        else if (key == "Variant") {
            std::string v(value);
            for (char& c : v) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
            variant960_ = v != "standard" && !v.empty();
        }
    }
    void startMoves() override {
        ++report.games;
        if (!plays_[0] && !plays_[1]) {
            skip_ = true;
            skipPgn(true);
        }
        if (variant960_ || (result_ != "1-0" && result_ != "0-1" && result_ != "1/2-1/2")) {
            skip_ = true;
            skipPgn(true);
        }
    }
    void move(std::string_view move, std::string_view) override {
        if (!skip_ && static_cast<int>(moves_.size()) < s_.maxPly) moves_.emplace_back(move);
    }
    void endPgn() override {
        skipPgn(false);
        if (skip_) {
            ++report.skipped;
            return;
        }
        Position pos;
        if (fen_.empty()) pos.setStartpos(false);
        else if (Position::fenLooksLike960(fen_) || !pos.setFen(fen_, false)) {
            ++report.skipped;
            return;
        }
        const int whiteScore = result_ == "1-0" ? 2 : result_ == "0-1" ? 0 : 1;
        for (const std::string& san : moves_) {
            const Move m = pos.parseSan(san);
            if (m == Move::NO_MOVE) {
                ++report.badMoves;
                break;
            }
            const bool white = pos.sideToMove() == Color::WHITE;
            if (plays_[white ? 0 : 1] && (s_.side == 0 || (s_.side == 1) == white)) {
                Stats& st = table_[EntryKey{pos.polyglotKey(), encode(m)}];
                ++st.games;
                st.score += static_cast<std::uint32_t>(white ? whiteScore : 2 - whiteScore);
                ++report.positions;
            }
            pos.makeMove(m);
        }
        ++report.used;
    }

   private:
    const BookMakeSettings& s_;
    std::unordered_map<EntryKey, Stats, EntryKeyHash>& table_;
    std::string fen_, result_;
    bool variant960_ = false;
    bool skip_ = false;
    bool plays_[2] = {true, true};  // White, Black: the moves of this side count
    std::vector<std::string> moves_;
};

}  // namespace

bool makePolyglotBook(const std::string& pgnFile, const std::string& binFile, const BookMakeSettings& s,
                      BookMakeReport& report, std::string& error) {
    std::ifstream in(pgnFile, std::ios::binary);
    if (!in) {
        error = "cannot read " + pgnFile;
        return false;
    }
    std::unordered_map<EntryKey, Stats, EntryKeyHash> table;
    BookVisitor vis(s, table);
    chess::pgn::StreamParser parser(in);
    parser.readGames(vis);
    report = vis.report;
    if (report.used == 0) {
        error = "no usable game " + (s.player.empty() ? "" : "of " + s.player + " ") + "in " + pgnFile;
        return false;
    }

    struct Out {
        std::uint64_t key;
        std::uint16_t move;
        std::uint32_t score;
    };
    std::vector<Out> entries;
    std::uint32_t maxScore = 0;
    for (const auto& [k, st] : table) {
        if (st.games < static_cast<std::uint32_t>(s.minGames) || st.score == 0) continue;
        entries.push_back({k.key, k.move, st.score});
        maxScore = std::max(maxScore, st.score);
    }
    if (entries.empty()) {
        error = "no book move left (minimum games " + std::to_string(s.minGames) + ")";
        return false;
    }
    std::sort(entries.begin(), entries.end(), [](const Out& a, const Out& b) {
        if (a.key != b.key) return a.key < b.key;
        if (a.score != b.score) return a.score > b.score;
        return a.move < b.move;
    });

    std::ofstream out(binFile, std::ios::binary | std::ios::trunc);
    if (!out) {
        error = "cannot write " + binFile;
        return false;
    }
    for (const Out& e : entries) {
        std::uint64_t w = e.score;
        if (maxScore > 65535) w = std::max<std::uint64_t>(1, w * 65535 / maxScore);
        writeBE(out, e.key, 8);
        writeBE(out, e.move, 2);
        writeBE(out, w, 2);
        writeBE(out, 0, 4);
    }
    out.close();
    if (!out) {
        error = "cannot write " + binFile;
        return false;
    }
    report.entries = entries.size();
    std::size_t keys = 0;
    for (std::size_t i = 0; i < entries.size(); ++i)
        if (i == 0 || entries[i].key != entries[i - 1].key) ++keys;
    report.keys = keys;
    return true;
}

}  // namespace sice
