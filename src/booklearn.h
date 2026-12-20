// SiCE – tools: book learning (FR-63, SPEC EXT-43). The scores of SiCE's first searches after
// leaving the book rate the book moves it played; later games prefer well-rated moves. The data
// lives in a small text file outside the repository ("<key> <move> <sum> <count>" per line).
#pragma once

#include <cstdint>
#include <map>
#include <string>
#include <utility>
#include <vector>

#include "book.h"

namespace sice {

class BookLearning {
   public:
    // Number of own searches after the book whose scores rate the book moves.
    static constexpr int SEARCHES = 6;

    // Loads the file (missing file = empty table). Returns false only on a read error.
    bool load(const std::string& file);
    bool save() const;
    const std::string& file() const { return file_; }

    // Scales the weights of learned moves: weight * (100 + average) / 100, the factor kept
    // within 10 % and 300 %, the average score in centipawns within +-300.
    void adjust(Key key, std::vector<PolyglotBook::Entry>& entries) const;

    // Per game: book moves played by SiCE and the scores of the searches after the book.
    void newGame();
    void bookMovePlayed(Key key, Move m);
    // Adds the score of an own search after the book; learns once enough scores are in.
    // Returns true if the table changed (and was saved).
    bool searchScore(int score);
    // Learns from the scores collected so far (at least 2), e.g. at the end of a game.
    bool finishGame();

   private:
    bool learn();
    struct Stat {
        int sum = 0;
        int count = 0;
    };
    std::map<std::pair<Key, std::uint16_t>, Stat> table_;
    std::string file_;
    std::vector<std::pair<Key, Move>> played_;
    std::vector<int> scores_;
    bool learned_ = false;
};

}  // namespace sice
