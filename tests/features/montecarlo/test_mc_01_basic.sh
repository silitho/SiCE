#!/bin/bash
# EXT-54 Monte Carlo analysis
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-54"
P=("position startpos moves e2e4 e7e5 g1f3 b8c6 f1c4" "montecarlo games 30 depth 5")
out="$(uci "${P[@]}")"
has "head line" "$out" '^Monte Carlo: 30 games at depth 5, Black to move$'
has "progress" "$out" '^info string montecarlo: games 10/30 \+[0-9]+ =[0-9]+ -[0-9]+'
sum="$(printf '%s\n' "$out" | sed -nE 's/^Black wins ([0-9.]+) %, draws ([0-9.]+) %, loses ([0-9.]+) %.*/\1 \2 \3/p' | awk '{print ($1+$2+$3 > 99.7 && $1+$2+$3 < 100.3) ? "100" : $0}')"
eq "the rates add up to 100 %" "$sum" "100"
has "continuations start with 3..." "$out" '^ *3\.\.\. ?[A-Za-z]'
r() { printf '%s\n' "$1" | sed -n '/^Monte Carlo/,$p'; }
if [ "$(r "$out")" = "$(r "$(uci "${P[@]}")")" ]; then pass "the same seed gives the same result"; else fail "results differ"; fi
has "game is over" "$(uci "position fen 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1" "montecarlo games 2")" '^info string montecarlo: the game is over in this position'
has "wrong arguments" "$(uci "montecarlo games x")" '^info string error: usage: montecarlo '
finish
