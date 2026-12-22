#!/bin/bash
# NFR-01, TOOL-02 perft values of Anhang A, C960-03
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "NFR-01  Anhang A, depth 1 to 5"
while IFS=';' read -r fen d1 d2 d3 d4 d5; do
    case "$fen" in \#*|"") continue ;; esac
    c960=false; case "$fen" in *HFhf*|*HBhb*) c960=true ;; esac
    got=""
    for d in 1 2 3 4 5; do got="$got $(nodes "$(sice --option "UCI_Chess960=$c960" perft $d "$fen")")"; done
    eq "$fen" "${got# }" "$d1 $d2 $d3 $d4 $d5"
done < "$DATA/perft_positions.epd"
section "TOOL-02  divide"
out="$(sice divide 3)"
eq "Nodes" "$(nodes "$out")" "8902"
eq "sum of the 20 root moves" "$(printf '%s\n' "$out" | awk '/^[a-h][1-8][a-h][1-8]: /{n++; s+=$2} END{print n, s}')" "20 8902"
finish
