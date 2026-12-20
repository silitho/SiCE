// SiCE – tunable search constants (FR-109, SPEC EXT-22).
// Every constant is a hidden UCI option of the same name (listed by "uci" only in builds with
// the CMake option SICE_TUNE), so that SPSA tuners (OpenBench, tools/spsa/spsa.py) can set
// them. The "tune" command prints them in the OpenBench SPSA format. The defaults are the
// SPSA-tuned values (ME-45, 1000 iterations).
#pragma once

namespace sice::tune {

//  name               default  min    max    SPSA step (c_end)
#define SICE_TUNABLES(X)                    \
    X(RazorBase, 198, 0, 600, 20)           \
    X(RazorDepth, 145, 0, 400, 15)          \
    X(RfpMargin, 84, 20, 200, 8)            \
    X(RfpMaxDepth, 8, 3, 12, 1)             \
    X(NmpBase, 4, 1, 6, 1)                  \
    X(NmpDepthDiv, 4, 2, 8, 1)              \
    X(NmpEvalDiv, 208, 50, 600, 20)         \
    X(NmpVerifyDepth, 13, 6, 20, 1)         \
    X(LmpBase, 3, 0, 10, 1)                 \
    X(LmpMaxDepth, 8, 3, 12, 1)             \
    X(FutilityBase, 99, 0, 300, 10)        \
    X(FutilityDepth, 102, 30, 250, 10)      \
    X(FutilityMaxDepth, 6, 2, 10, 1)        \
    X(SeeQuietMargin, 59, 10, 150, 6)       \
    X(SeeNoisyMargin, 98, 30, 250, 10)     \
    X(LmrBase, 756, 0, 1500, 50)            \
    X(LmrDivisor, 2251, 1000, 4000, 100)    \
    X(LmrHistoryDiv, 5819, 2000, 20000, 500) \
    X(AspDelta, 15, 5, 50, 2)               \
    X(AspDivisor, 53, 10, 200, 8)           \
    X(ProbCutMargin, 192, 50, 400, 15)      \
    X(ProbCutImproving, 45, 0, 150, 5)

#define SICE_TUNE_DECLARE(name, def, lo, hi, step) inline int name = def;
SICE_TUNABLES(SICE_TUNE_DECLARE)
#undef SICE_TUNE_DECLARE

}  // namespace sice::tune
