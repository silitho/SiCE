#!/bin/bash
# TOOL-02 perft and divide; all values of Anhang A are in core/perft/test_perft.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "TOOL-02"
K="r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"
eq "perft 5, start position" "$(nodes "$(sice perft 5)")" "4865609"
eq "perft 4 with FEN (A2)" "$(nodes "$(sice perft 4 "$K")")" "4085603"
ok "output ends with Nodes" test "$(sice perft 3 | tail -1)" = "Nodes: 8902"
out="$(sice divide 3)"
eq "divide: one line per root move" "$(printf '%s\n' "$out" | grep -cE '^[a-h][1-8][a-h][1-8][qrbn]?: [0-9]+$')" "20"
eq "divide: the lines add up" "$(printf '%s\n' "$out" | awk -F': ' '/^[a-h][1-8]/{s+=$2} END{print s}')" "8902"
ok "divide ends with Nodes" test "$(printf '%s\n' "$out" | tail -1)" = "Nodes: 8902"
eq "UCI mode" "$(nodes "$(uci "position fen $K" "perft 3")")" "97862"
eq "console mode" "$(nodes "$(con "fen $K" "perft 3")")" "97862"
finish
