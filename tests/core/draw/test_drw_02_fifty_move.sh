#!/bin/bash
# DRW-02 fifty-move rule
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "DRW-02  B8: half-move counter 99, no mate in 1"
eq "score" "$(score "$(uci "position fen 8/8/8/8/3k4/8/8/K6R w - - 99 120" "go depth 6")")" "cp 0"
s="$(score "$(uci "position fen 8/8/8/8/3k4/8/8/K6R w - - 0 1" "go depth 6")")"
ok "same position with counter 0 is won ($s)" test "${s#* }" -gt 0
section "DRW-02  a mating move counts even with counter 99"
eq "B1 with counter 99" "$(score "$(uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 99 120" "go depth 5")")" "mate 1"
finish
