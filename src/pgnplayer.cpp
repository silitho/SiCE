// SiCE – tools: player names in PGN tags and command arguments (FR-176, SPEC EXT-86).
#include "pgnplayer.h"

#include <algorithm>
#include <cctype>

#include "options.h"

namespace sice {

namespace {

// Lower-case words. Bytes of UTF-8 letters outside ASCII belong to the word and are compared as
// they are.
std::vector<std::string> nameWords(const std::string& s) {
    std::vector<std::string> words;
    std::string w;
    for (const char c : s) {
        const unsigned char u = static_cast<unsigned char>(c);
        if (u >= 0x80 || std::isalnum(u)) {
            w += static_cast<char>(u < 0x80 ? std::tolower(u) : u);
        } else if (!w.empty()) {
            words.push_back(w);
            w.clear();
        }
    }
    if (!w.empty()) words.push_back(w);
    return words;
}

}  // namespace

bool playerMatches(const std::string& query, const std::string& name) {
    const std::vector<std::string> wanted = nameWords(query);
    std::vector<std::string> words = nameWords(name);
    if (wanted.empty()) return false;
    // Whole words first, so that an initial cannot take the word that another one needs.
    std::vector<std::string> open;
    for (const std::string& w : wanted) {
        const auto it = std::find(words.begin(), words.end(), w);
        if (it != words.end()) words.erase(it);
        else open.push_back(w);
    }
    // At least one whole word of two letters or more has to agree: initials alone say nothing.
    if (std::none_of(wanted.begin(), wanted.end(), [&](const std::string& w) {
            return w.size() >= 2 && std::find(open.begin(), open.end(), w) == open.end();
        }))
        return false;
    for (const std::string& w : open) {
        const auto it = std::find_if(words.begin(), words.end(), [&](const std::string& n) {
            return (w.size() == 1 || n.size() == 1) && n[0] == w[0];
        });
        if (it == words.end()) return false;
        words.erase(it);
    }
    return true;
}

std::string takePlayerName(const std::vector<std::string>& tok, std::size_t& i,
                           std::initializer_list<const char*> keywords) {
    std::string name;
    for (; i < tok.size(); ++i) {
        const std::string low = toLower(tok[i]);
        if (std::any_of(keywords.begin(), keywords.end(), [&](const char* k) { return low == k; })) break;
        name += (name.empty() ? "" : " ") + tok[i];
    }
    name.erase(std::remove(name.begin(), name.end(), '"'), name.end());
    return name;
}

}  // namespace sice
