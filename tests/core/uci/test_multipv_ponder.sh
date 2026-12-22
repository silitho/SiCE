#!/bin/bash
# SRC-09 MultiPV and Ponder option
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-09  MultiPV 3, go depth 8"
py <<'P'
from uciclient import *
e = Engine({"MultiPV": 3})
_, move, lines = e.go("startpos", "depth 8")
by = {}
for l in infos(lines):
    by.setdefault(int(value(l, "depth")), []).append(l)
check("three lines for each depth 1 to 8", sorted(by) == list(range(1, 9)) and all([value(l, "multipv") for l in v] == ["1", "2", "3"] for v in by.values()))
check("three different first moves", all(len({value(l, "pv") for l in v}) == 3 for v in by.values()))
check("sorted by score", all([int(value(l, "cp")) for l in v] == sorted((int(value(l, "cp")) for l in v), reverse=True) for v in by.values()))
check("no lowerbound or upperbound lines", not any("bound" in l for l in lines))
check("bestmove is the first line", value(by[8][0], "pv") == move, move)
e.option("MultiPV", 1)
check("MultiPV 1 shows one line per depth", not any(value(l, "multipv") != "1" for l in infos(e.go("startpos", "depth 6")[2])))
e.quit()
P
section "UCI-08  bestmove with ponder move"
has "bestmove e2e4 ponder ..." "$(uci "position startpos" "go depth 8")" '^bestmove [a-h][1-8][a-h][1-8] ponder [a-h][1-8][a-h][1-8]'
finish
