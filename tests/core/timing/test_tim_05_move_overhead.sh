#!/bin/bash
# TIM-05 Move Overhead
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-05"
py <<'P'
from uciclient import *
e = Engine({"Move Overhead": 500})
for pos in ["startpos"] + ["fen " + f for f in wac(3)]:
    e.send("ucinewgame")
    ms, _, _ = e.go(pos, "wtime 2000 btime 2000")
    check("Move Overhead 500, 2 s left: at most 1500 ms", ms is not None and ms <= 1500, f"{ms:.0f} ms")
e.quit()
P
finish
