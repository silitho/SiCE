#!/bin/bash
# SRC-02 pruning and extensions, EXT-06 switches
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-02  a compile switch for each technique"
src="$(cat "$PROJECT_DIR/src/search.cpp")"
for f in NullMove LMR Futility ReverseFutility Razoring LateMovePruning MateDistancePruning CheckExtension SeePruning; do
    has "$f" "$src" "constexpr bool $f = (true|false);"
done
section "EXT-06  options"
out="$(printf 'uci\n' | sice)"
has "Tactical Mode" "$out" '^option name Tactical Mode type check default false$'
has "Use LMR" "$out" '^option name Use LMR type check default true$'
has "Null Move Pruning" "$out" '^option name Null Move Pruning type check default true$'
has "Reduction" "$out" '^option name Reduction type spin default 100 min 0 max 200$'
has "Reduction 250 is limited" "$(uci "setoption name Reduction value 250")" '^info string warning: Reduction out of range, set to 200$'
base="$(nodes "$(sice bench 9)")"
for o in "Tactical Mode=true" "Use LMR=false" "Null Move Pruning=false" "Reduction=50"; do
    n="$(nodes "$(sice --option "$o" bench 9)")"
    ok "$o changes bench 9 ($base, $n)" test "${n:-$base}" -ne "$base"
done
finish
