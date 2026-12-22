#!/bin/bash
# SRC-03 move ordering
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-03  the hash move comes first (seen at the root)"
py <<'P'
from uciclient import *
e = Engine()
_, _, lines = e.go("startpos", "movetime 4000")
prev = None; seen = bad = 0
for l in lines:
    if " pv " in l and "bound" not in l:
        prev = value(l, "pv")
    elif "currmove" in l and l.split()[-1] == "1" and prev:
        seen += 1; bad += value(l, "currmove") != prev
if seen: check("currmove 1 is the best move of the iteration before", bad == 0, f"{seen} iterations")
else: skip("no currmove line in 4 s")
e.quit()
P
skip "order of the other moves: SPEC checks it only through games (NFR-05)"
finish
