#!/bin/bash
# TIM-07 stable mate
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-07  B1"
py <<'P'
from uciclient import *
e = Engine()
ms, move, _ = e.go(B1, "wtime 60000 btime 60000")
check("a1a8 within 500 ms", move == "a1a8" and ms <= 500, f"{move}, {ms:.1f} ms")
e.quit()
P
finish
