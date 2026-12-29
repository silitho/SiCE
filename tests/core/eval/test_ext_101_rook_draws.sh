#!/bin/bash
# EXT-101 draw factor of a rook and two pawns against a rook (ME-455)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-101"
py <<'P'
import random
from uciclient import *
def fen(pieces, stm):                                        # pieces: [(file, rank, letter)], rank 0 = first rank
    b = {(f, r): c for f, r, c in pieces}; rows = []
    for r in range(7, -1, -1):
        row, n = "", 0
        for f in range(8):
            if (f, r) in b: row += (str(n) if n else "") + b[f, r]; n = 0
            else: n += 1
        rows.append(row + (str(n) if n else ""))
    return "/".join(rows) + f" {stm} - - 0 1"
def ahead(k, p): return abs(k[0] - p[0]) <= 1 and k[1] > p[1]
def factor(k, pawns):                                        # White is the stronger side
    hit = any(ahead(k, p) for p in pawns)
    gap = abs(pawns[0][0] - pawns[1][0])
    if gap == 0: return 16
    return 48 if gap in (2, 7) and hit else 64
def scale(t): return int(t.get("scale", "64/64").split("/")[0])
rnd = random.Random(455); e = Engine(); bad = []; asym = []; seen = {}
for i in range(1500):
    sq = rnd.sample([(f, r) for f in range(8) for r in range(1, 7)], 2)
    rest = rnd.sample([(f, r) for f in range(8) for r in range(8) if (f, r) not in sq], 4)
    K, k, R, r = rest
    if max(abs(K[0] - k[0]), abs(K[1] - k[1])) <= 1: continue
    # no king stands in the line of a rook, so that both sides may be to move
    if any(x[0] == y[0] or x[1] == y[1] for x, y in ((R, k), (r, K))) or any(abs(k[0] - p[0]) == 1 and k[1] == p[1] + 1 for p in sq): continue
    f = fen([(*K, "K"), (*k, "k"), (*R, "R"), (*r, "r")] + [(*p, "P") for p in sq], rnd.choice("wb"))
    t = evaluate(e, f); want = factor(k, sq)
    if t["white"] > 0:
        seen[want] = seen.get(want, 0) + 1
        if scale(t) != want: bad.append((f, want, scale(t)))
    m = evaluate(e, mirror(f))
    if t["stm"] != m["stm"] or scale(t) != scale(m): asym.append(f)
check("the factors of the SPEC", not bad and all(seen.get(k, 0) >= 5 for k in (16, 48, 64)), f"{seen}, {bad[:3]}")
check("symmetric in mirrored positions (EVL-04)", not asym, str(asym[:3]))

f = "8/4R3/5pk1/8/5p2/8/7r/5K2 b - - 0 73"                    # lichess.org/QYuTSLoJ
t = evaluate(e, f)
check("the game of the bot: scale 16/64, below one pawn", scale(t) == 16 and 0 < -t["white"] < 100, str(t["white"]))
for name, g in (("an enemy pawn", "8/p3R3/5pk1/8/5p2/8/P6r/5K2 b - - 0 1"), ("two rooks each", "8/r3R3/5pk1/8/5p2/8/R6r/5K2 b - - 0 1")):
    check(f"not used with {name}", scale(evaluate(e, g)) == 64)
e.quit()
P
finish
