// SiCE – tools: a position in words for the command "explain" (FR-174, SPEC EXT-84).
#pragma once

#include <string>
#include <vector>

#include "evaluate.h"
#include "language.h"

namespace sice {

// Describes the position in short sentences, one per line: the verdict, the evaluation
// terms of `trace` from the heaviest to the lightest and the worst piece of each side. Terms below
// 0.15 pawns are left out. Values are in pawns from White's point of view, as in "eval".
std::vector<std::string> explainPosition(const Position& pos, const EvalTrace& trace, Language lang);

}  // namespace sice
