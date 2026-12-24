// SiCE – tools: Polyglot opening book reader (SPEC section 12, BOK-01 to BOK-08).
// The position key is the chess-library Zobrist key, which is Polyglot-compatible (appendix D).
#pragma once

#include <cstdint>
#include <string>
#include <vector>

#include "position.h"

namespace sice {

enum class BookStatus { Ok, NotFound, Empty, Damaged };

class PolyglotBook {
   public:
    struct Entry {
        Move move;
        int weight;
    };

    // Opens a book, which stays closed unless the result is Ok. An empty name closes it (Ok).
    // NotFound also covers unreadable files (BOK-06), Empty and Damaged see BOK-09.
    BookStatus open(const std::string& name);
    void close() { path_.clear(); }
    bool isOpen() const { return !path_.empty(); }
    const std::string& path() const { return path_; }

    // All legal book moves of the position with their weights (book order).
    std::vector<Entry> probe(const Position& pos) const;

   private:
    std::string path_;
};

// Sum of the weights, and the rounded share of one weight in percent (0 if the total is 0).
long long totalWeight(const std::vector<PolyglotBook::Entry>& entries);
int weightPercent(int weight, long long total);

// Chooses a move from the entries: drops moves below `filterPercent` of the total weight, then
// takes the heaviest move (bestMove) or a weighted random one. NO_MOVE if nothing is left.
Move chooseBookMove(const std::vector<PolyglotBook::Entry>& entries, int filterPercent, bool bestMove,
                    std::uint64_t seed);

// Resolves a book name: as given (absolute or relative to the working directory), then
// books/<name> and <name> next to the executable. Empty string if not found.
std::string findBook(const std::string& name);

// FR-111, SPEC EXT-24: builds a Polyglot book from the main lines of PGN games.
struct BookMakeSettings {
    int maxPly = 30;    // half-moves per game that go into the book
    int minGames = 3;   // a move needs at least this many games
    int side = 0;       // 0 both colours, 1 only White's moves, 2 only Black's moves
    std::string player; // only the moves of this player (FR-176), empty: all players
};
struct BookMakeReport {
    std::size_t games = 0, used = 0, skipped = 0, badMoves = 0, positions = 0, entries = 0, keys = 0;
};
// Weight per move: 2 per win + 1 per draw of the side that played it, scaled to 16 bits.
// Moves that never scored are left out. Returns false with `error` set on failure.
bool makePolyglotBook(const std::string& pgnFile, const std::string& binFile, const BookMakeSettings& s,
                      BookMakeReport& report, std::string& error);

}  // namespace sice
