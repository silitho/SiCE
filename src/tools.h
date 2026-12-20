// SiCE – tools: perft / divide (FR-71) and the bench position list (FR-70).
#pragma once

#include <ostream>
#include <string>
#include <vector>

#include "position.h"

namespace sice {

// Prints "Nodes: <n>" (and, for divide, one line "<move>: <n>" per root move first).
void runPerft(Position& pos, int depth, bool divide, std::ostream& out);

// Fixed list of bench positions (TOOL-01).
const std::vector<std::string>& benchPositions();

}  // namespace sice
