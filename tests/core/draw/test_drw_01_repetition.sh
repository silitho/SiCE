#!/bin/bash
# DRW-01 threefold repetition
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "DRW-01  B7: f6g8 repeats the start position for the third time"
B7="position startpos moves g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1"
out="$(uci "$B7" "go depth 6 searchmoves f6g8")"
eq "score" "$(score "$out")" "cp 0"
eq "bestmove" "$(best "$out")" "f6g8"
finish
