#!/bin/bash
# BOK-07 no book in Chess960 mode
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "BOK-07"
B=("setoption name OwnBook value true" "setoption name MainBookFile value $DATA/book_e4.bin")
hasnt "standard mode: book move" "$(uci "${B[@]}" "position startpos" "go depth 5")" '^info depth'
out="$(uci "${B[@]}" "setoption name UCI_Chess960 value true" "position startpos" "go depth 5")"
has "Chess960 mode: search" "$out" '^info depth 5 '
hasnt "no error" "$out" 'info string error'
finish
