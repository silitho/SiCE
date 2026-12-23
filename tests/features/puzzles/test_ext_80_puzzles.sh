#!/bin/bash
# EXT-80 puzzles: training positions from the games of a PGN file (FR-162)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

EXAMPLE="1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 1-0"
MATE='^r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - bm Qxf7#; dm 1; pv Qxf7#; id "'
# game <file> <moves> [tag lines] : appends a game
game() { { printf '%s\n' '[Event "Test"]' "${@:3}"; printf '\n%s\n\n' "$2"; } >> "$TMP/$1.pgn"; }
puzzles() { local f="$1"; shift; OUT="$(sice puzzles "$TMP/$f.pgn" "$TMP/$f.epd" "$@" 2>&1)"; RC=$?; }
lines() { grep -c . "$TMP/$1.epd"; }

section "EXT-80  example of the SPEC"
game one "$EXAMPLE" '[White "Smith; J."]' '[Black "The \"Fox\""]' '[Date "2026.12.20"]' '[Result "1-0"]'
puzzles one time 200; eq "exit code" "$RC" 0
has "position, bm, dm and pv" "$(cat "$TMP/one.epd")" "$MATE"
has "id: names, date and move, ; becomes , and \" becomes '" "$(cat "$TMP/one.epd")" "id \"Smith, J\\. - The .?'Fox.?', 2026\\.12\\.20, move 4\";\$"
has "message per game" "$OUT" "^info string puzzles: game 1 plies 6 found $(lines one)\$"
has "last message: as many puzzles as lines" "$OUT" "^info string puzzles: wrote .* games 1 puzzles $(lines one) time [0-9]+ ms\$"
e="$(sice epd "$TMP/one.epd" 200 2>&1)"; hasnt "epd reads every line" "$e" '[Ee]rror|[Ii]nvalid|skipped'
has "epd solves the position" "$e" "^Solved: $(lines one)/$(lines one) "
game two "$EXAMPLE" '[Result "1-0"]'; game two "$EXAMPLE" '[Result "1-0"]'
puzzles two time 200; eq "the same game twice: the position is written once" "$(grep -cE "$MATE" "$TMP/two.epd")" 1
has "without Date: no date in the id" "$(cat "$TMP/two.epd")" 'id "[^,"]*, move 4";$'

section "EXT-80  errors and options"
sice puzzles "$TMP/missing.pgn" "$TMP/x.epd" > "$TMP/o" 2>&1; eq "missing PGN file: exit code" "$?" 1
has "missing PGN file: message" "$(cat "$TMP/o")" '^info string error: puzzles: '
sice puzzles "$TMP/one.pgn" > /dev/null 2>&1; eq "no output file: exit code" "$?" 2
for a in "margin x" "time x" "foo 1"; do
    # shellcheck disable=SC2086
    puzzles one $a; eq "$a: exit code" "$RC" 2
done
for a in "margin 0" "margin 10001" "margin -5" "margin 99999999999999999999999" "time 0" "time -5" "time -99999999999999999999999"; do
    # shellcheck disable=SC2086
    puzzles one time 100 $a; eq "$a: nearest allowed value, exit code" "$RC" 0
done
printf '%s\n' "$EXAMPLE" > "$TMP/notag.pgn"; puzzles notag time 100; eq "game without any tag: exit code" "$RC" 1
puzzles one time 200; before="$(cat "$TMP/one.epd")"
sice --option UCI_LimitStrength=true --option UCI_Elo=800 puzzles "$TMP/one.pgn" "$TMP/w.epd" time 200 > /dev/null 2>&1
eq "full strength also with UCI_LimitStrength" "$(cat "$TMP/w.epd")" "$before"
printf 'old line\n' > "$TMP/c.epd"; con "puzzles $TMP/one.pgn $TMP/c.epd time 200" > /dev/null; eq "console: same file, an old one is replaced" "$(cat "$TMP/c.epd")" "$before"
uci "puzzles $TMP/one.pgn $TMP/u.epd time 200" isready > /dev/null; eq "UCI: same file" "$(cat "$TMP/u.epd")" "$before"

section "EXT-80  which positions are puzzles"
QUEEN='^r1bqkbnr/pppp1ppp/2n5/4Q3/4P3/8/PPPP1PPP/RNB1KBNR b KQkq - bm Nxe5;'
game take "1. e4 e5 2. Qh5 Nc6 3. Qxe5+ Nxe5 *"; puzzles take time 200
hasnt "played recapture on the same square: no puzzle" "$(cat "$TMP/take.epd")" "$QUEEN"
game miss "1. e4 e5 2. Qh5 Nc6 3. Qxe5+ Be7 *"; puzzles miss time 200
has "the same recapture missed: puzzle, Black to move" "$(cat "$TMP/miss.epd")" "$QUEEN ce [0-9]+; pv Nxe5.*; id \".*, move 3\\.\\.\\.\";\$"
game only "1. Qb7+ Kxb7 *" '[SetUp "1"]' '[FEN "k7/2Q5/8/8/8/8/8/7K w - - 0 1"]'; puzzles only time 200
hasnt "only one legal move: no puzzle" "$(cat "$TMP/only.epd")" '^k7/1Q6/'
game quiet "1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 *"; puzzles quiet time 200; eq "opening without a mistake: exit code" "$RC" 0; eq "opening without a mistake: no puzzle" "$(lines quiet)" 0
game bad "1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf8# 1-0"; puzzles bad time 200
has "illegal move: the game counts up to there" "$OUT" '^info string puzzles: game 1 plies 6 '
has "illegal move: the position before it is the last one and a puzzle" "$(cat "$TMP/bad.epd")" "$MATE"
game skip "$EXAMPLE" '[Variant "Crazyhouse"]'; game skip "$EXAMPLE" '[SetUp "1"]' '[FEN "not a position"]'; game skip "$EXAMPLE"
puzzles skip time 200; has "other variant and invalid FEN are skipped" "$OUT" '^info string puzzles: wrote .* games 1 puzzles '

section "EXT-80  every line"
game many "1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 4. Bxc6 h5 5. Nxe5 dxc6 6. Qxh5 g6 7. Nxg6 Bg4 0-1" '[White "A"]' '[Black "B"]'
game many "1. d4 d5 2. c4 e6 3. Nc3 Nf6 4. Bg5 Nbd7 5. cxd5 exd5 6. Nxd5 Nxd5 7. Bxd8 Bb4+ 8. Qd2 Bxd2+ 9. Kxd2 Kxd8 0-1" '[White "C"]' '[Black "D"]'
puzzles many time 300; n="$(lines many)"; ok "several puzzles ($n)" test "$n" -ge 2
has "last message: $n puzzles" "$OUT" "puzzles $n time"
eq "found adds up" "$(printf '%s\n' "$OUT" | sed -nE 's/.* found ([0-9]+)$/\1/p' | awk '{s += $1} END {print s}')" "$n"
SPEC='^[^ ]+ [wb] [^ ]+ [^ ]+ bm [^ ;]+; (ce -?[0-9]+|dm [0-9]+); pv [^ ;]+( [^ ;]+){0,7}; id "(A - B|C - D), move [0-9]+(\.\.\.)?";$'
eq "format" "$(grep -cE "$SPEC" "$TMP/many.epd")" "$n"
eq "pv begins with bm" "$(sed -E 's/.* bm ([^;]+);.* pv ([^ ;]+).*/\1 \2/' "$TMP/many.epd" | awk '$1 == $2' | wc -l | tr -d ' ')" "$n"
eq "move <n>... exactly with Black to move" "$(awk '($2 == "b") == ($0 ~ /\.\.\.";$/)' "$TMP/many.epd" | wc -l | tr -d ' ')" "$n"
puzzles many time 300 margin 1500; eq "margin 1500: exit code" "$RC" 0
ok "margin 1500: not more puzzles ($(lines many))" test "$(lines many)" -le "$n"
puzzles many time 300
py "$TMP/many.epd" <<'P'
import sys
from uciclient import *
# A second opinion with MultiPV 2. The limits of the SPEC are checked with 100 cp of tolerance, because it is another search.
e = Engine({"MultiPV": 2})
for l in open(sys.argv[1]):
    fen = " ".join(l.split()[:4]) + " 0 1"
    e.send("ucinewgame"); _, _, ls = e.go("fen " + fen, "movetime 1000"); s = {}
    for x in ls:
        m = re.match(r"^info depth \d+ .*multipv ([12]) score (cp|mate) (-?\d+) ", x)
        if m and "bound" not in x: s[int(m[1])] = max(-1000, min(1000, int(m[3]))) if m[2] == "cp" else (1000 if int(m[3]) > 0 else -1000)
    check(f"{re.search('id .*', l)[0]}: clearly best move, second below +300, best not lost", len(s) == 2 and s[1] - s[2] >= 100 and s[2] < 400 and s[1] >= -200, s)
e.quit()
P
finish
