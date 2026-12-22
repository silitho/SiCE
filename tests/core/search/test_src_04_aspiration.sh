#!/bin/bash
# SRC-04 aspiration windows
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-04  WAC.001 to WAC.030, go depth 15"
py <<'P'
from uciclient import *
e = Engine()
bad = total = bound = early = failed = 0
for f in wac(30):
    e.send("ucinewgame")
    ms, move, lines = e.go("fen " + f, "depth 15", 120)
    failed += move is None
    for l in lines:
        if not l.startswith("info depth") or " score " not in l:
            continue
        total += 1
        m = re.search(r" score (cp|mate) -?\d+((?: lowerbound| upperbound)*) ", l)
        bad += m is None or len(m.group(2).split()) > 1
        if m and m.group(2):
            bound += 1; early += int(value(l, "depth")) < 5
check("all 30 searches end", failed == 0)
check("every score has no suffix or exactly one", bad == 0 and total > 0, f"{total} lines")
check("lowerbound/upperbound occur", bound > 0, f"{bound} lines")
check("none before depth 5", early == 0)
e.quit()
P
finish
