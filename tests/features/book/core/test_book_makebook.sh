#!/bin/bash
# EXT-24 makebook, use of the book
. "$(dirname "${BASH_SOURCE[0]}")/../../../lib/common.sh"

section "EXT-24  own book with OwnBook and MainBookFile"
for i in 1 2 3; do printf '[Event "t"]\n[Result "1-0"]\n\n1. c4 e5 2. Nc3 1-0\n\n'; done > "$TMP/t.pgn"
out="$(uci "makebook $TMP/t.pgn $TMP/t.bin")"
has "message" "$out" 'info string makebook: games 3 used 3 skipped 0 bad moves 0'
has "message with the file" "$out" "info string makebook: wrote $TMP/t.bin entries 2 positions 2 time [0-9]+ ms"
out="$(uci "setoption name OwnBook value true" "setoption name MainBookFile value $TMP/t.bin" "position startpos" "go depth 5")"
eq "book move" "$(best "$out")" "c2c4"; hasnt "without search" "$out" '^info depth'
finish
