// SiCE – tunable search constants (FR-109, SPEC EXT-22).
// Every constant is a hidden UCI option of the same name (listed by "uci" only in builds with
// the CMake option SICE_TUNE), so that SPSA tuners (OpenBench, tools/spsa/spsa.py) can set
// them. The "tune" command prints them in the OpenBench SPSA format. The defaults are the
// SPSA-tuned values (ME-341, 60,000 games with 25,000 nodes per move on the evaluation of 0.3.68).
#pragma once

namespace sice::tune {

//  name               default  min    max    SPSA step (c_end)
#define SICE_TUNABLES(X)                    \
    X(RazorBase, 223, 0, 600, 20)           \
    X(RazorDepth, 182, 0, 400, 15)          \
    X(RfpMargin, 76, 20, 200, 8)            \
    X(RfpMaxDepth, 6, 3, 12, 1)             \
    X(NmpBase, 4, 1, 6, 1)                  \
    X(NmpDepthDiv, 3, 2, 8, 1)              \
    X(NmpEvalDiv, 175, 50, 600, 20)         \
    X(NmpVerifyDepth, 13, 6, 20, 1)         \
    X(LmpBase, 5, 0, 10, 1)                 \
    X(LmpMaxDepth, 7, 3, 12, 1)             \
    X(FutilityBase, 88, 0, 300, 10)        \
    X(FutilityDepth, 101, 30, 250, 10)      \
    X(FutilityMaxDepth, 7, 2, 10, 1)        \
    X(SeeQuietMargin, 43, 10, 150, 6)       \
    X(SeeNoisyMargin, 88, 30, 250, 10)     \
    X(LmrBase, 836, 0, 1500, 50)            \
    X(LmrDivisor, 2038, 1000, 4000, 100)    \
    X(LmrHistoryDiv, 5066, 2000, 20000, 500) \
    X(AspDelta, 14, 5, 50, 2)               \
    X(AspDivisor, 55, 10, 200, 8)           \
    X(ProbCutMargin, 191, 50, 400, 15)      \
    X(ProbCutImproving, 44, 0, 150, 5)

#define SICE_TUNE_DECLARE(name, def, lo, hi, step) inline int name = def;
SICE_TUNABLES(SICE_TUNE_DECLARE)
#undef SICE_TUNE_DECLARE

}  // namespace sice::tune
