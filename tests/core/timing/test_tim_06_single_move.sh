#!/bin/bash
# TIM-06 single legal move
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-06  B2"
py <<'P'
from uciclient import *
e = Engine()
ms, move, _ = e.go(B2, "wtime 60000 btime 60000")
check("h1g1 within 50 ms", move == "h1g1" and ms <= 50, f"{move}, {ms:.1f} ms")
e.quit()
P
finish
