#!/bin/bash
# TOOL-03 eval
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "TOOL-03"
F="r1bqk2r/ppp2ppp/2n2n2/2bpp3/4P3/2NP1N2/PPP1BPPP/R1BQ1RK1 b kq - 0 7"
out="$(sice eval "$F")"
has "columns Mg, Eg and blended" "$(printf '%s\n' "$out" | grep '^Term')" '(Mg|mg).*(Eg|eg)'
for t in Material "Piece-square tables" Mobility "King safety" "Pawn structure" "Passed pawns" Total; do has "term $t" "$out" "^$t "; done
has "phase" "$out" '[Pp]hase'
w="$(white_eval "$out")"
s="$(printf '%s\n' "$out" | sed -nE 's/^Eval \([Ss]ide to move\): *([+-]?[0-9]+).*/\1/p')"
eq "side to move (Black) = minus the value for White" "$s" "$((-w))"
eq "UCI mode" "$(white_eval "$(uci "position fen $F" eval)")" "$w"
eq "console mode" "$(white_eval "$(con "fen $F" eval)")" "$w"
finish
