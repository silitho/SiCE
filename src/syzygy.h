// SiCE – layer 5/tools: Syzygy tablebases via Fathom (SPEC section 13, TB-01 to TB-04).
// WDL is probed in the search, DTZ only at the root (SRC-08).
#pragma once

#include <string>
#include <vector>

#include "position.h"

namespace sice::tb {

constexpr int PROBE_FAILED = -3;

// Loads the tables from `path` (several folders separated by ':' or ';' on Windows).
// An empty path unloads them. Returns false if no table was found.
bool init(const std::string& path);
int tableCount();
int largest();  // 0 = no tablebases

// True if the position can be probed: few enough pieces (at most the largest table and at
// most maxPieces, FR-53 SyzygyProbeLimit), no castling rights.
bool probeable(const Position& pos, int maxPieces = 7);

// WDL from the side to move: -2 loss, -1 blessed loss, 0 draw, 1 cursed win, 2 win,
// PROBE_FAILED otherwise. Only for positions with a 50-move counter of 0 (Fathom).
int probeWdl(const Position& pos);

// Root: ranks the legal moves with DTZ (WDL as fallback) and returns the moves that keep the
// best result under the 50-move rule, plus the root result (-2..2). False if not available.
// With rule50 false (FR-53 Syzygy50MoveRule), cursed wins and blessed losses count as wins
// and losses.
bool probeRoot(const Position& pos, std::vector<Move>& keep, int& wdl, bool rule50 = true, int maxPieces = 7);

}  // namespace sice::tb
