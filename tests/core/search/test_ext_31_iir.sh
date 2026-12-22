#!/bin/bash
# EXT-31 internal iterative reduction
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-31 internal iterative reduction"
src="$(cat "$PROJECT_DIR/src/search.cpp")"
for f in InternalIterativeReduction; do has "compile switch $f is on" "$src" "constexpr bool $f = true;"; done
a="$(nodes "$(sice bench)")"
b="$(nodes "$(sice bench)")"
eq "bench is reproducible" "$a" "$b"
eq "bench node count of this version" "$a" "$BENCH_NODES"
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-31"
finish
