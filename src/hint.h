// SiCE – tools: the theme of a move for the console command "hint 1" (FR-175, SPEC EXT-85).
#pragma once

#include <string>
#include <vector>

#include "language.h"
#include "position.h"

namespace sice {

// Names the idea of the legal move `best` in a few words. Squares are never named; a piece only
// where it is part of the theme ("advance a passed pawn"). `pv` is the line of the search starting with `best` (empty for a book move), `score` its
// value for the side to move (0 for a book move).
std::string hintTheme(const Position& pos, Move best, const std::vector<Move>& pv, int score, Language lang);

}  // namespace sice
