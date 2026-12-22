#!/bin/bash
# EXT-21 exit codes and faulty lines of epd
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-21  exit codes"
echo 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - id "T"; am f3 g4;' > "$TMP/t.epd"
x() { sice epd "$@" > /dev/null 2>&1; echo $?; }
eq "no file" "$(x)" "2"; eq "missing file" "$(x /nicht/da)" "1"
eq "time abc" "$(x "$TMP/t.epd" abc)" "2"
eq "valid call" "$(x "$TMP/t.epd" 50)" "0"
: > "$TMP/leer.epd"; eq "no usable position" "$(x "$TMP/leer.epd" 50)" "1"
section "EXT-21  faulty lines are skipped"
printf '# comment\nkein fen bm e4;\nrnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - bm e5;\nrnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - id "x";\n' > "$TMP/f.epd"
cat "$TMP/t.epd" >> "$TMP/f.epd"
out="$(sice epd "$TMP/f.epd" 50 2>&1)"
eq "line numbers of the messages" "$(printf '%s\n' "$out" | sed -nE 's/^info string error: epd line ([0-9]+): .*/\1/p' | tr '\n' ' ')" "2 3 4 "
has "the valid line is searched" "$out" '^Solved: 1/1 '
finish
