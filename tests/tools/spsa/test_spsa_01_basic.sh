#!/bin/bash
# EXT-22 SPSA tuning of the search
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

# SICE_TUNE_ENGINE: optional path of a build with -DSICE_TUNE=ON
section "EXT-22"
O="RazorBase RazorDepth RfpMargin RfpMaxDepth NmpBase NmpDepthDiv NmpEvalDiv NmpVerifyDepth LmpBase LmpMaxDepth FutilityBase FutilityDepth FutilityMaxDepth SeeQuietMargin SeeNoisyMargin LmrBase LmrDivisor LmrHistoryDiv AspDelta AspDivisor ProbCutMargin ProbCutImproving"
P="^option name ($(echo $O | tr ' ' '|')) type spin"
listed() { printf 'uci\n' | "$1" --no-ini | grep -cE "$P"; }
eq "normal build lists none of the 22 options" "$(listed "$ENGINE")" "0"
out="$(sice tune)"
eq "tune prints 22 lines" "$(printf '%s\n' "$out" | grep -cE "^($(echo $O | tr ' ' '|')), int, [0-9]+\.0, [0-9]+\.0, [0-9]+\.0, [0-9.]+, 0\.002\$")" "22"
has "default of RazorBase" "$out" '^RazorBase, int, 198\.0, 0\.0, 600\.0, '
has "--option RazorBase=300" "$(sice --option "RazorBase=300" tune)" '^RazorBase, int, 300\.0, '
eq "defaults: bench unchanged" "$(nodes "$(sice bench)")" "$BENCH_NODES"
ok "LmrBase 500 changes bench" test "$(nodes "$(sice --option LmrBase=500 bench)")" != "$BENCH_NODES"
if [ -n "$SICE_TUNE_ENGINE" ]; then eq "SICE_TUNE build lists all 22 options" "$(listed "$SICE_TUNE_ENGINE")" "22"
else skip "SICE_TUNE build: set SICE_TUNE_ENGINE"; fi
finish
