// SiCE – tools: random start positions for endgame training in console mode (FR-163, SPEC EXT-81).
#pragma once

#include <cstdint>
#include <string>

#include "search.h"

namespace sice::endgame {

constexpr int MAX_PIECES = 7;  // kings included, as many as the largest Syzygy tables

enum class Status {
    BadMaterial,  // not a material such as KRK, KBNK or KRPKR
    NoPosition,   // no position that White wins (tables), or no suitable position at all
    Won,          // the tables show a win for White
    Unknown       // no table covers this material
};

struct Start {
    Status status = Status::BadMaterial;
    std::string material;  // upper case, e.g. "KBNK"
    std::string fen;
};

// Draws a random legal position with White to move from `material`: White's pieces first, then
// Black's, both starting with K. The win comes from the tables that `set` allows (Syzygy, then
// the bitbases). Positions that White wins at once by a capture, a promotion or mate are left out.
Start randomStart(const std::string& material, const SearchSettings& set, std::uint64_t seed);

}  // namespace sice::endgame
