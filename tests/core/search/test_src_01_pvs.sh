#!/bin/bash
# SRC-01 iterative deepening, quiescence search, shared hash table
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-01  B1 and B2 at depth 3"
out="$(uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1" "go depth 3")"
eq "B1" "$(score "$out") $(best "$out")" "mate 1 a1a8"
out="$(uci "position fen 8/8/8/8/8/5k2/q7/7K w - - 0 1" "go depth 3")"
eq "B2" "$(score "$out") $(best "$out")" "mate -1 h1g1"
section "SRC-01  quiescence search: a defended pawn is not taken at depth 1"
hasnt "Qxd5 loses the queen" "$(uci "position fen 4k3/8/4p3/3p4/8/8/3Q4/4K3 w - - 0 1" "go depth 1")" '^bestmove d2d5'
section "SRC-01  the hash table keeps results"
py <<'P'
from uciclient import *
e = Engine()
a = int(value(infos(e.go("startpos", "depth 12")[2])[-1], "nodes"))
b = int(value(infos(e.go("startpos", "depth 12")[2])[-1], "nodes"))
check("second search of the same position needs fewer nodes", b < a, f"{a}, then {b}")
e.quit()
P
finish
