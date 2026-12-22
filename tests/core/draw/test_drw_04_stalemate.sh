#!/bin/bash
# DRW-04 stalemate
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "DRW-04  B4"
out="$(uci "position fen 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1" "go depth 5")"
has "score" "$out" '^info depth 0 score cp 0'
eq "bestmove" "$(best "$out")" "0000"
section "DRW-04  the search knows that Qf7 is stalemate"
eq "Qf7 is a draw" "$(score "$(uci "position fen 7k/8/6K1/8/8/8/5Q2/8 w - - 0 1" "go depth 5 searchmoves f2f7")")" "cp 0"
finish
