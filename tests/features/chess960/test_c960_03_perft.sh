#!/bin/bash
# C960-03 perft in Chess960 mode
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "C960-03  A7 and A8, depth 5"
while IFS='|' read -r fen n; do eq "$fen" "$(nodes "$(sice --option UCI_Chess960=true perft 5 "$fen")")" "$n"; done <<'T'
bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9|8146062
1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1|5499831
T
finish
