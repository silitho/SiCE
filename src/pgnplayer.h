// SiCE – tools: player names in PGN tags and command arguments (FR-176, SPEC EXT-86).
#pragma once

#include <cstddef>
#include <initializer_list>
#include <string>
#include <vector>

namespace sice {

// True if every word of `query` occurs in the PGN name, in any order and without regard to case.
// A single letter stands for a word with that initial on either side: "Carlsen, M" matches
// "Carlsen, Magnus" and the other way round. Punctuation separates words.
bool playerMatches(const std::string& query, const std::string& name);

// Reads a player name of one or more words from tok[i] on, up to the next keyword or the end,
// and moves i behind it. Double quotes around the name are dropped.
std::string takePlayerName(const std::vector<std::string>& tok, std::size_t& i,
                           std::initializer_list<const char*> keywords);

}  // namespace sice
