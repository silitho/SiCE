#!/bin/bash
# EXT-26 history tables
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-26 history tables"
src="$(cat "$PROJECT_DIR/src/search.cpp")"
for f in CounterMoves ContinuationHistory CaptureHistory; do has "compile switch $f is on" "$src" "constexpr bool $f = true;"; done
a="$(nodes "$(sice bench)")"
b="$(nodes "$(sice bench)")"
eq "bench is reproducible" "$a" "$b"
eq "bench node count of this version" "$a" "$BENCH_NODES"
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-26"
finish
