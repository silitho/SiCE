#!/bin/bash
# EXT-39 bullet correction
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-39"
py <<'P'
from uciclient import *
e = Engine()
for pos in ["startpos"] + ["fen " + f for f in wac(3)]:
    e.send("ucinewgame")
    ms, _, _ = e.go(pos, "wtime 1000 btime 1000 winc 0 binc 0")
    check("1 s left: bestmove within 150 ms", ms is not None and ms <= 150, f"{ms:.0f} ms")
e.quit()
P
skip "time losses in 300 games with 1 s + 0.01 s: validation/selfplay/selfplay.py EXT-39"
finish
