#!/bin/bash
# EXT-25 hint, analyze, annotate
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-25  hint"
has "mate in 1" "$(con "fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" hint)" '^Hint: Ra8# \(a1a8\), score #1'
section "EXT-25  analyze"
py <<'P'
from uciclient import *
e = Engine(std=False); row = r"^ *\d+ +[+-]?[#\d.-]+ +[\d.]+s +\d+ +\S+"
e.send("new"); e.send("analyze"); _, l, ls = e.wait(r"^ *8 +[+-]", 20)
d = [int(x.split()[0]) for x in ls if re.match(row, x)]
check("lines with rising depth", l and len(d) > 3 and d == sorted(d), d)
e.send("e4"); _, l, _ = e.wait("^Side to move: black", 5); check("e4: board, Black to move", l)
_, l, _ = e.wait(r"^ *6 +[+-].*s +\d+ +(\d+\.+ *)?\S+", 20); check("analysis goes on", l)
e.send("exit"); _, l, _ = e.wait("^Analysis stopped", 5); check("exit: Analysis stopped", l)
e.quit()
P
section "EXT-25  annotate"
printf '[Event "t"]\n[Result "1-0"]\n\n1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf7# 1-0\n' > "$TMP/t.pgn"
out="$(sice annotate "$TMP/t.pgn" "$TMP/o.pgn" time 300 2>&1)"; eq "exit code" "$?" "0"
has "message" "$out" '^info string annotate: wrote .* games 1 marked [1-9]'
pgn="$(tr '\n' ' ' < "$TMP/o.pgn")"
has "3... Nf6 is marked with \$4 and a line" "$pgn" 'Nf6 \$4 \{#1\} \('
has "4. Qxf7# {#1}" "$pgn" '4\. Qxf7# \{#1\}'
has "annotator" "$pgn" '\[Annotator "SiCE [0-9.]+"\]'
sice annotate "$TMP/gibtsnicht.pgn" "$TMP/x.pgn" > /dev/null 2>&1; eq "missing PGN file: exit code" "$?" "1"
sice annotate "$TMP/t.pgn" "$TMP/x.pgn" margin x > /dev/null 2>&1; eq "margin x: exit code" "$?" "2"
for a in "time -5" "time 0" "time -99999999999999999999999" "time 50 margin 0" "time 50 margin -5" "time 50 margin 99999999999999999999999"; do
    # shellcheck disable=SC2086
    out="$(sice annotate "$TMP/t.pgn" "$TMP/x.pgn" $a 2>&1)"; eq "$a: nearest allowed value, exit code" "$?" 0
    has "$a: the game is written" "$out" '^info string annotate: wrote .* games 1 '
done
finish
