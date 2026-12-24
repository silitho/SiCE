// SiCE – tools: names of the openings with their ECO codes (ME-357, SPEC EXT-97).
#pragma once

#include <string>

#include "position.h"

namespace sice {

struct Opening {
    const char* eco;    // "C65"
    const char* name;   // "Ruy Lopez: Berlin Defense", English, UTF-8
    const char* moves;  // from the start position in SAN
    std::string text() const { return std::string(eco) + " " + name; }
};

// The opening whose position is on the board, nullptr if it has no name. Never for Chess960.
const Opening* openingAt(const Position& pos);
// The opening of the game: the last position of the game that has a name.
const Opening* openingOfGame(const Position& pos);

}  // namespace sice
