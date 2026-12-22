#!/bin/bash
# EXT-41 UCI_ShowWDL
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-41"
py <<'P'
from math import exp
from uciclient import *
A = (18.94778672, -1.30417379, 11.02244471, 82.69127513)
B = (11.97683806, -13.80931661, -21.19561386, 97.22071071)

def model(cp, ply):
    """w and l in permille, formula of the SPEC"""
    m = min(160, ply) / 64
    a = ((A[0] * m + A[1]) * m + A[2]) * m + A[3]
    b = ((B[0] * m + B[1]) * m + B[2]) * m + B[3]
    x = max(-2000, min(2000, cp))
    return 1000 / (1 + exp((a - x) / b)), 1000 / (1 + exp((a + x) / b))

R = re.compile(r" score (cp|mate) (-?\d+)(?: (?:lower|upper)bound)? wdl (\d+) (\d+) (\d+)(?: (?:lower|upper)bound)? ")
e = Engine()
e.send("uci"); _, _, ls = e.wait("^uciok")
check("option", "option name UCI_ShowWDL type check default false" in ls)
_, _, ls = e.go("startpos", "depth 8"); check("off: no wdl", not any("wdl" in l for l in ls))
e.option("UCI_ShowWDL", "true")

# White to move at move 1, Black to move, late move number (limit of 160 half moves), clear advantage
P = (("startpos", "startpos", 0), ("Black to move", "startpos moves e2e4", 1),
     ("move 30", "fen r4rk1/pp3ppp/2p5/4n3/4P3/2N5/PPP2PPP/R4RK1 b - - 0 30", 59),
     ("move 120", "fen 4r1k1/5ppp/8/8/8/8/5PPP/4RBK1 w - - 0 120", 238),
     ("queen up", "fen rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", 0))
for name, pos, ply in P:
    e.send("ucinewgame"); _, _, ls = e.go(pos, "depth 10"); ls = [l + " " for l in ls if l.startswith("info depth") and " score " in l]
    ms = [R.search(l) for l in ls]
    check(f"{name}: wdl after every score", ls and all(ms), f"{len(ls)} lines")
    ms = [m for m in ms if m]
    check(f"{name}: sum 1000", ms and all(sum(int(m[i]) for i in (3, 4, 5)) == 1000 for m in ms))
    worst = 0
    for m in ms:
        if m[1] == "cp":
            w, l = model(int(m[2]), ply); worst = max(worst, abs(w - int(m[3])), abs(l - int(m[5])))
    check(f"{name}: values of the model (rounding)", ms and worst <= 1, f"largest difference {worst:.2f}")
for name, pos, want in (("B1", B1, "wdl 1000 0 0"), ("B2", B2, "wdl 0 0 1000")):
    _, _, ls = e.go(pos, "depth 5"); l = infos(ls)[-1]
    check(f"{name}: {want}", " score mate " in l and want in l, l[:80])
e.option("UCI_ShowWDL", "false")
_, _, ls = e.go("startpos", "depth 8"); check("off again: no wdl", not any("wdl" in l for l in ls))
e.quit()
P
finish
