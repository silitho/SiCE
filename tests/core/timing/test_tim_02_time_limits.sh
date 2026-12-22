#!/bin/bash
# TIM-02 soft and hard limit
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-02"
py <<'P'
from uciclient import *
e = Engine()
for go, lim in (("wtime 60000 btime 60000", 12000), ("wtime 1000 btime 1000 winc 0", 950)):
    for pos in ("startpos", "fen " + wac(2)[1]):
        e.send("ucinewgame")
        ms, _, _ = e.go(pos, go)
        check(f"go {go}: at most {lim} ms", ms is not None and ms <= lim, f"{ms:.0f} ms")
e.quit()
P
finish
