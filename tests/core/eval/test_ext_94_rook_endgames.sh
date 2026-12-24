#!/bin/bash
# EXT-94 passed pawns and kings in rook endgames (ME-292)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-94  parameters"
hasnt "uci does not list them" "$(uci uci)" "name RE_"
while read -r n lo hi; do
    out="$(uci "setoption name $n value $lo" "setoption name $n value $hi")"
    hasnt "$n: $lo and $hi are accepted" "$out" "warning|error"
    has "$n: $((lo - 1)) is out of range" "$(uci "setoption name $n value $((lo - 1))")" "warning: $n out of range"
    has "$n: $((hi + 1)) is out of range" "$(uci "setoption name $n value $((hi + 1))")" "warning: $n out of range"
done <<'T'
RE_PASSED 0 50
RE_KDIST 0 50
RE_CONN 0 50
RE_RPAWN -50 0
RE_KATT 0 50
T
TUNER="${SICE_TUNER:-$(dirname "$ENGINE")/tuner}"
if [ -x "$TUNER" ]; then
    printf '%s\n' '8/8/3p4/1p1k2K1/p7/P4r2/1PR5/8 w - - 0 1 c9 "0-1";' '8/ppp4p/1P6/2P4p/P3kp2/4r3/1R4KP/8 b - - 0 1 c9 "1/2-1/2";' > "$TMP/r.epd"
    "$TUNER" --data "$TMP/r.epd" --out "$TMP/r.txt" --iterations 1 --params RE_PASSED,RE_KDIST,RE_CONN,RE_RPAWN,RE_KATT > "$TMP/log" 2>&1
    eq "tuner --params: exit code" "$?" 0
    eq "tuner --params: the profile has all five" "$(grep -cE 'RE_(PASSED|KDIST|CONN|RPAWN|KATT) ' "$TMP/r.txt")" 5
else skip "tuner --params: no tuner next to the program"; fi

section "EXT-94  evaluation"
py "$PROJECT_DIR/tools/sprt/rook_endgames.epd" <<'P'
import sys
from uciclient import *
NAMES = ("RE_PASSED", "RE_KDIST", "RE_CONN", "RE_RPAWN", "RE_KATT")
STD, ZERO = (50, 17, 37, -21, 22), (0, 0, 0, 0, 0)
def board(fen):                                              # {(file, rank): piece}, rank 0 = first rank
    b = {}
    for r, row in enumerate(fen.split()[0].split("/")):
        f = 0
        for c in row:
            if c.isdigit(): f += int(c)
            else: b[f, 7 - r] = c; f += 1
    return b
def dist(a, b): return max(abs(a[0] - b[0]), abs(a[1] - b[1]))
def features(fen):                                           # factor of each parameter, White minus Black
    b, out = board(fen), [0] * 5
    kings = {c: s for s, c in b.items() if c in "Kk"}
    for sign, own, opp, king, foe, up, last in ((1, "P", "p", "K", "k", 1, 7), (-1, "p", "P", "k", "K", -1, 0)):
        k, x = kings[king], kings[foe]
        pawns, theirs = ([s for s, c in b.items() if c == p] for p in (own, opp))
        for f, r in pawns:
            if any(abs(g - f) <= 1 and (q - r) * up > 0 for g, q in theirs): continue
            out[0] += sign
            out[1] += sign * (dist(x, (f, last)) - dist(k, (f, last)))
            out[2] += sign * any(abs(g - f) == 1 for g, _ in pawns)
            out[3] += sign * (f in (0, 7))
        out[4] += sign * sum(dist(k, s) == 1 for s in theirs)
    return out
e = Engine()
def ev(fen, v):
    for n, x in zip(NAMES, v): e.option(n, x)
    return evaluate(e, fen)
def rows(t, skip=()): return {k: v for k, v in t.items() if k not in skip}
DEPENDENT = ("Passed pawns", "Complexity", "Total", "white", "stm", "scale")

fens = [" ".join(l.split()[:4]) + " 0 1" for l in open(sys.argv[1]) if l.strip()]
rook = lambda f: [f.split()[0].count(c) for c in "RrNnBbQq"] in ([1, 1] + [0] * 6, [2, 2] + [0] * 6)
check("the file has rook endgames only", len(fens) > 1000 and all(map(rook, fens)), str(len(fens)))
fens = fens[::3] + ["8/8/8/8/1k6/pp5r/7r/K1RR4 w - - 0 1", "1r4k1/1r6/8/PP6/8/8/5R2/1K3R2 w - - 0 1"]
check("two rooks each are among them", sum(f.split()[0].count("R") == 2 for f in fens) >= 2)
zero = {f: ev(f, ZERO) for f in fens}

def formula(title, v):
    bad, moved = [], 0
    for f in fens:
        want = sum(a * b for a, b in zip(features(f), v))
        t = ev(f, v); got = t["Passed pawns"][1] - zero[f]["Passed pawns"][1]
        moved += want != 0
        if got != want or t["Passed pawns"][0] != zero[f]["Passed pawns"][0] or rows(t, DEPENDENT) != rows(zero[f], DEPENDENT):
            bad.append((f, want, got))
    check(f"{title}: formula of the SPEC, {len(fens)} positions", moved > 20 and not bad, f"{len(bad)} differ, {moved} changed, {bad[:3]}")
for i, n in enumerate(NAMES):
    formula(f"{n} alone", [(-37 if i == 3 else 37) if i == j else 0 for j in range(5)])
formula("all five, standard values", STD)
bad = []
for f in fens:
    a, b = ev(f, STD), ev(mirror(f), STD)
    if a["stm"] != b["stm"] or a["Passed pawns"][1] != -b["Passed pawns"][1]: bad.append(f)
check("symmetric in mirrored positions (EVL-04)", not bad, str(bad[:3]))
e.quit()

e = Engine()                                                 # nothing set: the standard values
got = [evaluate(e, f) for f in fens[:60]]
check("standard values are 50 / 17 / 37 / -21 / 22", got == [ev(f, STD) for f in fens[:60]])

other = [f for f in wac(300) if not rook(f)] + [
    "4k3/pp6/8/8/8/8/6PP/4K3 w - - 0 1", "4k2r/pp6/8/8/8/8/6PP/4K3 w - - 0 1", "4k2r/pp6/8/8/8/8/6PP/R3K2R w - - 0 1",
    "4k2r/pp6/8/8/8/5N2/6PP/4K2R w - - 0 1", "4k2r/pp3b2/8/8/8/5B2/6PP/4K2R w - - 0 1", "4k2q/pp6/8/8/8/8/6PP/4K2Q w - - 0 1",
    "4k2r/pp5q/8/8/8/8/6PP/Q3K2R w - - 0 1", "1rr1k2r/pp6/8/8/8/8/6PP/RR2K2R w - - 0 1"]
bad = [f for f in other if ev(f, ZERO) != ev(f, (50, 50, 50, -50, 50))]
check(f"no effect outside of rook endgames, {len(other)} positions", not bad, f"{len(bad)} change: {bad[:3]}")
e.quit()
P
finish
