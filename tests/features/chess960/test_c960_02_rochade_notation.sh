#!/bin/bash
# C960-02 castling notation
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

A8="position fen 1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1"
X="setoption name UCI_Chess960 value true"
section "C960-02  Chess960 mode"
out="$(uci "$X" "$A8" "divide 1")"
has "g1h1" "$out" '^g1h1: 1$'; has "g1b1" "$out" '^g1b1: 1$'
has "g1b1 is played" "$(uci "$X" "$A8 moves g1b1" d)" '^Fen: 1r4kr/8/8/8/8/8/8/2KR3R b hb - 1 1$'
eq "output of a castling move" "$(best "$(uci "$X" "$A8" "go depth 3 searchmoves g1h1")")" "g1h1"
section "C960-02  standard mode"
out="$(uci "position fen r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1" "divide 1")"
has "e1g1" "$out" '^e1g1: 1$'; has "e1c1" "$out" '^e1c1: 1$'
finish
