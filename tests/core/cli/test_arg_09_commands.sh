#!/bin/bash
# ARG-09 commands
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-09"
F="8/8/8/8/8/8/k7/4K2Q w - - 0 1"
out="$(sice eval "$F")"; rc=$?
ok "eval \"<FEN>\": $(white_eval "$out") > 0, code $rc" test "$rc" -eq 0 -a "$(white_eval "$out")" -gt 0
eq "FEN in several arguments" "$(white_eval "$(sice eval $F)")" "$(white_eval "$out")"
out="$(sice eval "kein fen" 2>&1)"; rc=$?
has "invalid FEN" "$out" '^info string error: invalid FEN'; eq "exit code" "$rc" "1"
eq "perft 3" "$(nodes "$(sice perft 3)")" "8902"
eq "divide 3 with FEN" "$(nodes "$(sice divide 3 "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1")")" "2812"
ok "bench 5 reports nodes" test "$(nodes "$(sice bench 5)")" -gt 0
finish
