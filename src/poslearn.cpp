// SiCE – tools: position learning (FR-120, SPEC EXT-56), see poslearn.h.
#include "poslearn.h"

#include <cstdio>
#include <fstream>
#include <sstream>

#include "search.h"
#include "tt.h"

namespace sice {

bool PositionLearning::load(const std::string& file) {
    file_ = file;
    entries_.clear();
    std::ifstream in(file);
    if (!in) return true;  // no file yet
    std::string line;
    while (std::getline(in, line)) {
        std::istringstream is(line);
        std::string key;
        unsigned move = 0;
        int score = 0, depth = 0;
        if (!(is >> key >> move >> score >> depth)) continue;  // faulty lines are skipped
        Key k = 0;
        try {
            k = static_cast<Key>(std::stoull(key, nullptr, 16));
        } catch (...) {
            continue;
        }
        if (move > 0xFFFF || depth < 1 || depth >= MAX_PLY || std::abs(score) >= VALUE_TB_WIN_IN_MAX_PLY) continue;
        auto it = entries_.find(k);
        if (it == entries_.end()) {
            if (entries_.size() >= MAX_ENTRIES) continue;
            entries_[k] = {static_cast<std::uint16_t>(move), score, depth};
        } else if (depth >= it->second.depth) {
            it->second = {static_cast<std::uint16_t>(move), score, depth};
        }
    }
    return !in.bad();
}

bool PositionLearning::record(Key key, Move move, int score, int depth) {
    auto it = entries_.find(key);
    if (it != entries_.end() && it->second.depth > depth) return true;
    if (it == entries_.end() && entries_.size() >= MAX_ENTRIES) return true;
    entries_[key] = {move.move(), score, depth};
    if (file_.empty()) return true;
    std::ofstream out(file_, std::ios::app);
    if (!out) return false;
    char buf[80];
    std::snprintf(buf, sizeof(buf), "%016llx %u %d %d\n", static_cast<unsigned long long>(key),
                  static_cast<unsigned>(move.move()), score, depth);
    out << buf;
    return static_cast<bool>(out);
}

void PositionLearning::fillTT() const {
    for (const auto& [key, e] : entries_) TT.store(key, Move(e.move), e.score, e.score, e.depth, BOUND_EXACT, true);
}

}  // namespace sice
