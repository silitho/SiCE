// SiCE – tools: position learning (FR-120, SPEC EXT-56). When the score of an own game search
// drops clearly below the score of the previous own search, the position of the new search is
// saved with its result. Later searches load the saved positions into the transposition table,
// so SiCE sees the problem earlier and does not walk into the same line again. The data lives
// in a small text file outside the repository ("<key> <move> <score> <depth>" per line).
#pragma once

#include <cstdint>
#include <string>
#include <unordered_map>

#include "position.h"

namespace sice {

class PositionLearning {
   public:
    // Upper limit of stored positions; the oldest are not dropped, new ones are ignored.
    static constexpr std::size_t MAX_ENTRIES = 100000;

    // Loads the file (missing file = empty table). Returns false only on a read error.
    bool load(const std::string& file);
    const std::string& file() const { return file_; }
    std::size_t size() const { return entries_.size(); }

    // Saves one position (appends a line to the file). A deeper entry of the same position
    // is kept. Returns false if the file cannot be written.
    bool record(Key key, Move move, int score, int depth);

    // Stores all learned positions in the transposition table (exact bound).
    void fillTT() const;

   private:
    struct Entry {
        std::uint16_t move = 0;
        int score = 0;
        int depth = 0;
    };
    std::string file_;
    std::unordered_map<Key, Entry> entries_;
};

}  // namespace sice
