// SiCE – layer 5: static evaluation (interface).
// Rodent IV compatible tapered evaluation; the parameters live in params.h (EvalParams).
#pragma once

#include <cstdint>
#include <vector>

#include "position.h"

namespace sice {

// Evaluation terms of version 1 (SPEC EVL-02), threats and space (EXT-34), piece terms and
// patterns (EXT-35), mating help in won endgames (EXT-36).
enum EvalTerm : int { T_MATERIAL, T_PST, T_MOBILITY, T_KING, T_PAWNS, T_PASSED, T_TEMPO, T_THREATS, T_SPACE, T_PIECES,
                      T_MATING, T_COMPLEXITY, T_NUM };
inline const char* const evalTermNames[T_NUM] = {"Material",     "Piece-square tables", "Mobility",
                                                 "King safety",  "Pawn structure",      "Passed pawns",
                                                 "Tempo",        "Threats",             "Space",
                                                 "Pieces",       "Mating help",         "Complexity"};

// Breakdown for the "eval" command (TOOL-03). All values from White's point of view.
struct EvalTrace {
    int mg[T_NUM] = {};
    int eg[T_NUM] = {};
    int blended[T_NUM] = {};
    int phase = 0;  // 0 (endgame) .. 24 (opening)
    int scale = 64;  // draw scaling of the stronger side (EXT-36), 64 = none
    int total = 0;   // sum of the blended terms times scale / 64 (White's view)
};

// Per-thread caches (FR-21, EVL-05): pawn hash, eval cache and material hash (FR-151). They clear
// themselves whenever an evaluation parameter changes (evalParamsVersion).
class EvalCache {
   public:
    EvalCache();
    struct PawnEntry {
        std::uint64_t key = 0;
        std::int16_t pawnMg = 0, pawnEg = 0, kingMg = 0, kingEg = 0;  // white minus black
    };
    struct EvalEntry {
        std::uint64_t key = 0;
        int score = 0;  // White's view
    };
    struct MaterialEntry {
        std::uint64_t key = 0;  // piece counts and program side, see materialKey
        int mg = 0, eg = 0;     // white minus black
    };
    void clear();
    void checkVersion();

    std::vector<PawnEntry> pawns;
    std::vector<EvalEntry> evals;
    std::vector<MaterialEntry> materials;
    std::uint32_t version = 0;
    // The side SiCE plays in the search that owns this cache (root side to move). It is kept here
    // and not globally, so that independent searches can run at the same time (FR-160).
    Color programSide = Color::WHITE;
};

// The side SiCE plays for evaluations without a cache ("eval" command: side to move, tuner: White).
// Keep* and Own/Opp weights apply relative to it. The search uses EvalCache::programSide instead.
void setProgramSide(Color c);
// FR-121 knowledge loss: positional terms (all but material and piece-square tables) are scaled
// to this percentage; 100 = full knowledge. Changing it clears the evaluation caches.
void setEvalKnowledge(int percent);
Color programSide();

// Static evaluation in centipawns from the point of view of the side to move. With a cache, its
// programSide applies.
int evaluate(const Position& pos, EvalCache* cache = nullptr);

// EvalBlur (Rodent IV): pseudo-random offset in [-blur/2, blur/2], from White's point of view.
// Reproducible: it depends only on the position key and the game seed (RandomSeed).
inline int evalBlurOffset(std::uint64_t key, std::uint64_t seed, int blur) {
    if (blur <= 0) return 0;
    return blur / 2 - static_cast<int>((key ^ seed) % static_cast<std::uint64_t>(blur));
}

// Evaluation with a breakdown per term (no caches). Returns the score for the side to move.
int evaluate(const Position& pos, EvalTrace& trace);

}  // namespace sice
