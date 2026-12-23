#!/bin/bash
# DRW-01 threefold repetition; positions of the game before the root count as a draw only at the third occurrence
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "DRW-01  B7: f6g8 repeats the start position for the third time"
B7="position startpos moves g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1"
out="$(uci "$B7" "go depth 6 searchmoves f6g8")"
eq "score" "$(score "$out")" "cp 0"
eq "bestmove" "$(best "$out")" "f6g8"

QUEEN="position fen 4k3/8/8/8/8/8/8/KQ6 b - - 0 1"
CYCLE="e8e7 a1a2 e7e8 a2a1"
# lost <name> <score> : below -500 cp or getting mated
lost() { case "$2" in "mate -"*) pass "$1 ($2)" ;; "cp "*) ok "$1 ($2)" test "${2#cp }" -lt -500 ;; *) fail "$1: got '$2'" ;; esac; }

section "DRW-01  B12: e8e7 leads to the second occurrence of a game position"
B12="$QUEEN moves $CYCLE"
lost "go depth 12" "$(score "$(uci "$B12" "go depth 12")")"
out="$(uci "$B12" "go depth 12 searchmoves e8e7")"
lost "go depth 12 searchmoves e8e7" "$(score "$out")"
eq "bestmove" "$(best "$out")" "e8e7"

section "DRW-01  B13: e8e7 leads to the third occurrence"
out="$(uci "$QUEEN moves $CYCLE $CYCLE" "go depth 12 searchmoves e8e7")"
eq "score" "$(score "$out")" "cp 0"

section "DRW-01  MCTS"
out="$(uci "setoption name Use MCTS value true" "$B12" "go nodes 20000 searchmoves e8e7")"
lost "B12, searchmoves e8e7" "$(score "$out")"
out="$(uci "setoption name Use MCTS value true" "$QUEEN moves $CYCLE $CYCLE" "go nodes 20000 searchmoves e8e7")"
eq "B13, searchmoves e8e7" "$(score "$out")" "cp 0"

section "DRW-01  bench has no game history"
eq "bench" "$(nodes "$(sice bench)")" "$BENCH_NODES"
finish
