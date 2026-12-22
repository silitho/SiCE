#!/bin/bash
# ARG-09 further commands: makebook, annotate, datagen, tune, epd; the others are in core/cli
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "ARG-09"
x() { sice "$@" > "$TMP/o" 2>&1; echo $?; }
printf '[Event "t"]\n[Result "1-0"]\n\n1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf7# 1-0\n' > "$TMP/t.pgn"
eq "makebook" "$(x makebook "$TMP/t.pgn" "$TMP/t.bin" min 1)" "0"; ok "book was written" test -s "$TMP/t.bin"
eq "annotate" "$(x annotate "$TMP/t.pgn" "$TMP/o.pgn" time 20)" "0"; ok "PGN was written" test -s "$TMP/o.pgn"
eq "datagen" "$(x datagen "$TMP/d.epd" 1 depth 2)" "0"; ok "file was written" test -e "$TMP/d.epd"
eq "tune" "$(x tune)" "0"
eq "tune prints 22 lines" "$(grep -c ', int, ' "$TMP/o")" "22"
head -3 "$DATA/wac.epd" > "$TMP/w.epd"
eq "epd" "$(x epd "$TMP/w.epd" 10)" "0"
for c in makebook annotate datagen epd; do eq "$c without arguments: exit code" "$(x $c)" "2"; done
finish
