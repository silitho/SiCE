#!/bin/bash
# TIM-03 movestogo
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-03"
py <<'P'
from uciclient import *
e = Engine()
ms, _, _ = e.go("startpos", "wtime 30000 btime 30000 movestogo 10")
check("30 s for 10 moves: 1500 to 6000 ms", ms is not None and 1500 <= ms <= 6000, f"{ms:.0f} ms")
worst = 0
for f in wac(5):
    e.send("ucinewgame")
    worst = max(worst, e.go("fen " + f, "wtime 30000 btime 30000 movestogo 40")[0])
check("30 s for 40 moves: at most 1.75 * 750 ms (+ 50 ms)", worst <= 1.75 * 750 + 50, f"worst {worst:.0f} ms")
e.quit()
P
finish
