#!/bin/bash
# C960-01 X-FEN and Shredder-FEN
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "C960-01"
p() { nodes "$(sice --option UCI_Chess960=true perft "$1" "$2")"; }
A7="bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w"
A8="1r4kr/8/8/8/8/8/8/1R4KR w"
eq "A7 Shredder-FEN, d1 to d4" "$(p 1 "$A7 HFhf - 2 9") $(p 2 "$A7 HFhf - 2 9") $(p 3 "$A7 HFhf - 2 9") $(p 4 "$A7 HFhf - 2 9")" "21 528 12189 326672"
eq "A7 X-FEN, d1 to d4" "$(p 1 "$A7 KQkq - 2 9") $(p 2 "$A7 KQkq - 2 9") $(p 3 "$A7 KQkq - 2 9") $(p 4 "$A7 KQkq - 2 9")" "21 528 12189 326672"
eq "A8 Shredder-FEN, d1 to d3" "$(p 1 "$A8 HBhb - 0 1") $(p 2 "$A8 HBhb - 0 1") $(p 3 "$A8 HBhb - 0 1")" "24 479 10954"
eq "A8 X-FEN, d1 to d3" "$(p 1 "$A8 KQkq - 0 1") $(p 2 "$A8 KQkq - 0 1") $(p 3 "$A8 KQkq - 0 1")" "24 479 10954"
finish
