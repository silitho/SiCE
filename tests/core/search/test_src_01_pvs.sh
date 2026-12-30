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
# a single position can need more nodes, because the history tables have changed, too
a = b = 0
for pos in ["startpos"] + ["fen " + f for f in (
        "r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R b KQkq - 3 3", "rnbqkb1r/pp2pppp/3p1n2/8/3NP3/2N5/PPP2PPP/R1BQKB1R b KQkq - 2 5",
        "r2q1rk1/pp2bppp/2n1bn2/3p4/3N4/2N1B3/PPP1BPPP/R2Q1RK1 w - - 0 11", "8/pp3k2/8/3p4/3P4/2B2K2/PP6/8 w - - 0 1",
        "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", "rnbqk2r/ppp1bppp/4pn2/3p4/2PP4/2N2N2/PP2PPPP/R1BQKB1R w KQkq - 4 5",
        "4rrk1/pp1n3p/3q2pQ/2p1pb2/2PP4/2P3N1/P2B2PP/4RRK1 b - - 7 19")]:
    e = Engine()
    a += int(value(infos(e.go(pos, "depth 12")[2])[-1], "nodes")); b += int(value(infos(e.go(pos, "depth 12")[2])[-1], "nodes"))
    e.quit()
check("second search of the same position needs fewer nodes, sum of 8 positions", b < a, f"{a}, then {b}")
P
finish
