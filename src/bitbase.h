// SiCE – layer 5/tools: built-in bitbases for up to 4 pieces (FR-105, SPEC EXT-18).
// WDL tables (win/draw/loss for the side to move) are computed in memory by retrograde
// analysis, without external files. They complement the Syzygy tablebases: the search uses
// them only where no Syzygy table answers.
#pragma once

#include "position.h"

namespace sice::bitbase {

constexpr int PROBE_FAILED = -3;
constexpr int MAX_PIECES = 4;
// Evaluation bonus for a position that the bitbases show as won (see search.cpp).
constexpr int KNOWN_WIN = 1000;

// Switches the bitbases on or off (UCI option `Bitbases`). Switching off keeps computed tables.
void setEnabled(bool on);
bool enabled();

// Schedules the tables that the search from `pos` may need: with at most 6 pieces, the
// material of `pos` (if it has at most 4 pieces) and every material with at most 4 pieces that
// captures and promotions can reach. A background thread computes them; probes use only
// finished tables.
void prepare(const Position& pos);

// Computes the tables for `pos` like prepare(), but waits until they are finished.
void prepareAndWait(const Position& pos);

// WDL from the side to move: -2 loss, 0 draw, 2 win, PROBE_FAILED if no finished table covers
// the position (more than 4 pieces, castling rights, en passant square, bitbases off).
// The 50-move rule is not taken into account.
int probe(const Position& pos);

// Number of finished tables and their memory in bytes.
int tableCount();
std::size_t memoryBytes();

}  // namespace sice::bitbase
