#!/bin/bash
# BOK-01 to BOK-09 opening book
. "$(dirname "${BASH_SOURCE[0]}")/../../../lib/common.sh"

E4=("setoption name OwnBook value true" "setoption name MainBookFile value $DATA/book_e4.bin")
A3=("setoption name OwnBook value true" "setoption name MainBookFile value $DATA/book_e4_a3.bin")
section "BOK-01  keys of Anhang D"
while IFS='|' read -r moves key; do
    case "$moves" in \#*) continue ;; esac
    key="$(echo $key)"; moves="$(echo $moves)"; [ -z "$key" ] && continue
    eq "${moves:-start position}" "$(uci "position startpos${moves:+ moves $moves}" d | sed -n 's/^Key: //p')" "$key"
done < "$DATA/polyglot_keys.txt"

section "BOK-02 to BOK-05"
export DATA
py <<'P'
import os
from uciclient import *
d = os.environ["DATA"]
e = Engine({"OwnBook": "true", "MainBookFile": d + "/book_e4.bin"})
ms, move, lines = e.go("startpos", "wtime 60000 btime 60000")
check("BOK-02: e2e4 within 50 ms", move == "e2e4" and ms <= 50, f"{move}, {ms:.1f} ms")
check("BOK-02: no info depth lines", not any(l.startswith("info depth") for l in lines))
e.option("GuideBookFile", d + "/book_e4.bin"); e.option("MainBookFile", d + "/book_e4_a3.bin"); e.option("BookFilter", 0)
check("BOK-02: guide book before main book", all((e.option("RandomSeed", s), e.go("startpos", "depth 1")[1])[1] == "e2e4" for s in range(1, 41)))
e.option("GuideBookFile", "<empty>")
def draw(n=100):
    c = {}
    for s in range(1, n + 1):
        e.option("RandomSeed", s); e.send("ucinewgame")
        m = e.go("startpos", "depth 1")[1]; c[m] = c.get(m, 0) + 1
    return c
e.option("BookFilter", 20); c = draw(); check("BOK-03: BookFilter 20, 100 seeds: never a2a3", c == {"e2e4": 100}, c)
e.option("BookFilter", 0); c = draw()
check("BOK-03: BookFilter 0: both moves, e2e4 far more often", set(c) == {"e2e4", "a2a3"} and c["e2e4"] > 3 * c["a2a3"], c)
e.option("BookBestMove", "true"); c = draw(); check("BOK-04: BookBestMove: always e2e4", c == {"e2e4": 100}, c)
e.option("BookBestMove", "false")
same = True
for s in range(1, 21):
    r = []
    for _ in range(2):
        e.option("RandomSeed", s); e.send("ucinewgame"); r.append(e.go("startpos", "depth 1")[1])
    same &= r[0] == r[1]
check("BOK-05: the same RandomSeed gives the same move", same)
e.quit()
P
section "BOK-02, UCI-05  searchmoves: search instead of book (since 0.3.71)"
out="$(uci "${E4[@]}" "position startpos" "go depth 1 searchmoves a2a3")"
eq "searchmoves a2a3: this move" "$(best "$out")" a2a3
has "searchmoves a2a3: SiCE searches" "$out" '^info depth'
has "searchmoves with the book move: also a search" "$(uci "${E4[@]}" "position startpos" "go depth 1 searchmoves e2e4")" '^info depth'
out="$(uci "${E4[@]}" "position startpos" "go depth 1 searchmoves a2a3" "go depth 1")"
eq "afterwards without searchmoves: book move" "$(best "$out")" e2e4
hasnt "without searchmoves: no search" "$(uci "${E4[@]}" "position startpos" "go depth 1")" '^info depth'
for g in "mate 1" infinite "ponder wtime 1000 btime 1000"; do
    has "go $g: no book" "$(uci "${E4[@]}" "position startpos" "go $g" stop)" '^info depth'
done
section "BOK-06"
out="$(uci "setoption name OwnBook value true" "setoption name MainBookFile value /gibtsnicht.bin" "position startpos" "go depth 4")"
has "message" "$out" '^info string error: book not found: /gibtsnicht.bin$'
has "SiCE searches" "$out" '^info depth 4 '
section "BOK-08"
L=("setoption name UCI_LimitStrength value true")
has "Elo 800: search instead of book" "$(uci "${E4[@]}" "${L[@]}" "setoption name UCI_Elo value 800" "position startpos" "go movetime 1000")" '^info depth'
hasnt "Elo 2800: book move" "$(uci "${E4[@]}" "${L[@]}" "setoption name UCI_Elo value 2800" "position startpos" "go movetime 200")" '^info depth'
# NpsLimit counts without UCI_LimitStrength as well: 1 to 100000 has the book depth of STR-02
nps() { uci "${E4[@]}" "setoption name UCI_LimitStrength value false" "setoption name NpsLimit value $1" "position startpos" "go depth 1"; }
has "NpsLimit 390: search (book depth 0)" "$(nps 390)" '^info depth'
for n in 0 391 100001; do
    out="$(nps $n)"
    eq "NpsLimit $n: book move" "$(best "$out")" e2e4; hasnt "NpsLimit $n: no search" "$out" '^info depth'
done
section "BOK-09"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
: > "$tmp/empty.bin"
{ cat "$DATA/book_e4.bin"; printf x; } > "$tmp/size.bin"                            # 17 bytes
{ printf '\377%.0s' {1..16}; cat "$DATA/book_e4.bin"; } > "$tmp/order.bin"           # keys descend
damaged() { # <option> <file> <expected message>
    out="$(uci "setoption name OwnBook value true" "setoption name $1 value $tmp/$2" "position startpos" "go depth 4")"
    eq "$1 $2: one message" "$(grep -c '^info string error: book ' <<< "$out")" 1
    has "$1 $2: $3" "$out" "^info string error: book is $3: $tmp/$2\$"
    has "$1 $2: SiCE searches" "$out" '^info depth 4 '
}
for o in MainBookFile GuideBookFile; do
    damaged $o empty.bin empty
    damaged $o size.bin damaged
    damaged $o order.bin damaged
done
out="$(uci "${E4[@]}" "setoption name GuideBookFile value $tmp/size.bin" "position startpos" "go depth 1")"
eq "damaged guide book: the main book still answers" "$(best "$out")" e2e4
for b in book_e4 book_e4_a3; do
    out="$(uci "setoption name OwnBook value true" "setoption name MainBookFile value $DATA/$b.bin" "position startpos" "go depth 1")"
    hasnt "$b: no message" "$out" 'error: book'; hasnt "$b: book move" "$out" '^info depth'
done
printf 'setoption name MainBookFile value %s\n' "$tmp/size.bin" > "$tmp/damaged.txt"
printf 'setoption name MainBookFile value /gibtsnicht.bin\n' > "$tmp/missing.txt"
has "profile with a damaged book: message" "$(uci "setoption name PersonalityFile value $tmp/damaged.txt")" '^info string error: book is damaged: '
hasnt "profile with a missing book: silent (PRF-03)" "$(uci "setoption name PersonalityFile value $tmp/missing.txt")" 'error: book'
finish
