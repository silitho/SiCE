#!/bin/bash
# BOK-01 to BOK-08 opening book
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
section "BOK-06"
out="$(uci "setoption name OwnBook value true" "setoption name MainBookFile value /gibtsnicht.bin" "position startpos" "go depth 4")"
has "message" "$out" '^info string error: book not found: /gibtsnicht.bin$'
has "SiCE searches" "$out" '^info depth 4 '
section "BOK-08"
L=("setoption name UCI_LimitStrength value true")
has "Elo 800: search instead of book" "$(uci "${E4[@]}" "${L[@]}" "setoption name UCI_Elo value 800" "position startpos" "go movetime 1000")" '^info depth'
hasnt "Elo 2800: book move" "$(uci "${E4[@]}" "${L[@]}" "setoption name UCI_Elo value 2800" "position startpos" "go movetime 200")" '^info depth'
finish
