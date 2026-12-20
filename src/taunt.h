// SiCE – layer 1: Taunting (FR-82, SPEC EXT-42). A short comment after each search, chosen by
// the score from SiCE's point of view, its change since the last move and whether SiCE captures.
// Own texts in the spirit of Rodent IV's option of the same name.
#pragma once

#include <cstdint>
#include <string>

namespace sice {

// NO_PREVIOUS: no earlier search in this game.
constexpr int TAUNT_NO_PREVIOUS = 1 << 30;

// Returns the comment (without "info string"). `score` and `previous` in centipawns from SiCE's
// point of view; mate scores are clamped by the caller.
std::string tauntText(int score, int previous, bool capture, std::uint64_t seed);

}  // namespace sice
