#!/bin/bash
# EXT-53 NormalizeEval
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-53"
py <<'P'
import math
from uciclient import *
A = (18.94778672, -1.30417379, 11.02244471, 82.69127513)
def a(ply):
    m = min(160, ply) / 64
    return ((A[0] * m + A[1]) * m + A[2]) * m + A[3]
fens = ["fen " + f for f in wac(30)]
base = Engine({"UCI_ShowWDL": "true"}); norm = Engine({"UCI_ShowWDL": "true", "NormalizeEval": "true"})
bad = n = near = nearbad = 0
for f in ["startpos"] + fens:
    for e in (base, norm):
        e.send("ucinewgame")
    r, s = infos(base.go(f, "depth 6")[2]), infos(norm.go(f, "depth 6")[2])
    ply = 0 if f == "startpos" else (f.split()[2] == "b")
    if len(r) != len(s):
        bad += 1; continue
    for x, y in zip(r, s):
        cx, cy = value(x, "cp"), value(y, "cp")
        if cx is None or abs(int(cx)) > 5000:
            bad += x.split()[8:10] != y.split()[8:10] if cx is None else cx != cy
            continue
        n += 1
        bad += abs(int(cy) - int(cx) * 100 / a(ply)) > 1
        if abs(int(cy) - 100) <= 3:
            near += 1; nearbad += abs(int(value(y, "wdl")) - 500) > 25
check("every score cp is divided by a(ply) and multiplied by 100", bad == 0 and n > 50, f"{n} lines, {bad} differ")
if near: check("score cp 100 means about 500 per mille", nearbad == 0, f"{near} lines")
else: skip("no line with a score near cp 100")
base.quit(); norm.quit()
P
mate="$(uci "setoption name NormalizeEval value true" "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1" "go depth 5")"
eq "mate score unchanged" "$(score "$mate")" "mate 1"
finish
