// SiCE – tools: a position in words for the command "explain" (FR-174, SPEC EXT-84).
#pragma once

#include <string>
#include <vector>

#include "evaluate.h"
#include "language.h"
#include "search.h"

namespace sice {

// Describes the position in short sentences, one per line: the verdict, the evaluation
// terms of `trace` from the heaviest to the lightest and the worst piece of each side. Terms below
// 0.15 pawns are left out. Values are in pawns from White's point of view, as in "eval".
// searchScore is the result of a short search (White's view, VALUE_NONE = none). It is mentioned if it
// finds a mate or if its verdict is at least two grades away from the one of the evaluation.
std::vector<std::string> explainPosition(const Position& pos, const EvalTrace& trace, int searchScore, Language lang);

}  // namespace sice
