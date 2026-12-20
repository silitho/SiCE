// SiCE – tools: book learning (FR-63, SPEC EXT-43).
#include "booklearn.h"

#include <algorithm>
#include <cstdio>
#include <fstream>
#include <sstream>

namespace sice {

bool BookLearning::load(const std::string& file) {
    table_.clear();
    file_ = file;
    std::ifstream in(file);
    if (!in) return true;  // no file yet: nothing learned
    std::string line;
    while (std::getline(in, line)) {
        std::istringstream ls(line);
        std::string keyHex;
        unsigned move = 0;
        Stat st;
        if (!(ls >> keyHex >> move >> st.sum >> st.count) || st.count <= 0) continue;
        Key key = 0;
        try {
            key = std::stoull(keyHex, nullptr, 16);
        } catch (...) {
            continue;
        }
        table_[{key, static_cast<std::uint16_t>(move)}] = st;
    }
    return !in.bad();
}

bool BookLearning::save() const {
    if (file_.empty()) return false;
    std::ofstream out(file_, std::ios::trunc);
    if (!out) return false;
    for (const auto& [k, st] : table_) {
        char buf[64];
        std::snprintf(buf, sizeof(buf), "%016llx", static_cast<unsigned long long>(k.first));
        out << buf << ' ' << k.second << ' ' << st.sum << ' ' << st.count << '\n';
    }
    return static_cast<bool>(out);
}

void BookLearning::adjust(Key key, std::vector<PolyglotBook::Entry>& entries) const {
    for (auto& e : entries) {
        const auto it = table_.find({key, e.move.move()});
        if (it == table_.end()) continue;
        const int avg = std::clamp(it->second.sum / it->second.count, -300, 300);
        const int factor = std::clamp(100 + avg, 10, 300);
        e.weight = std::max(1, static_cast<int>(static_cast<long>(e.weight) * factor / 100));
    }
}

void BookLearning::newGame() {
    played_.clear();
    scores_.clear();
    learned_ = false;
}

void BookLearning::bookMovePlayed(Key key, Move m) {
    played_.emplace_back(key, m);
    scores_.clear();  // only the searches after the last book move count
    learned_ = false;
}

bool BookLearning::searchScore(int score) {
    if (learned_ || played_.empty()) return false;
    scores_.push_back(std::clamp(score, -1000, 1000));
    if (static_cast<int>(scores_.size()) < SEARCHES) return false;
    return learn();
}

bool BookLearning::finishGame() {
    if (learned_ || played_.empty() || scores_.size() < 2) return false;
    return learn();
}

bool BookLearning::learn() {
    long sum = 0;
    for (int s : scores_) sum += s;
    const int v = std::clamp(static_cast<int>(sum / static_cast<long>(scores_.size())), -300, 300);
    for (const auto& [key, m] : played_) {
        Stat& st = table_[{key, m.move()}];
        st.sum += v;
        ++st.count;
    }
    learned_ = true;
    return save();
}

}  // namespace sice
