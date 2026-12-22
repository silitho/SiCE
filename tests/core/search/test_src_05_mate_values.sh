#!/bin/bash
# SRC-05 mate distance
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-05"
eq "B6, mate in 2" "$(score "$(uci "position fen 7k/8/5K2/8/8/8/8/R7 w - - 0 1" "go depth 8")")" "mate 2"
eq "B1, the shortest mate is kept at depth 8" "$(score "$(uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1" "go depth 8")")" "mate 1"
finish
