#!/bin/bash
# SRC-09 MultiPV
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-09  see core/uci/test_multipv_ponder.sh for order and scores"
out="$(uci "setoption name MultiPV value 3" "position startpos" "go depth 8")"
eq "lines per depth" "$(printf '%s\n' "$out" | awk '/^info depth .* multipv /{n[$3]++} END{for(d=1;d<=8;d++) s=s n[d] " "; print s}')" "3 3 3 3 3 3 3 3 "
out="$(uci "setoption name MultiPV value 5" "position fen 8/8/8/8/8/5k2/q7/7K w - - 0 1" "go depth 3")"
hasnt "not more lines than legal moves" "$out" 'multipv 2 '
eq "bestmove" "$(best "$out")" "h1g1"
finish
