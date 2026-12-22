#!/bin/bash
# EXT-38 complexity
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-38"
eq "Mg in the start position" "$(term "$(sice eval)" Complexity mg)" "0"
py <<'P'
from uciclient import *
e = Engine()
bad = mg = sign = nz = 0
for f in wac(300) + ["4k3/pp6/8/8/8/P7/P7/4K3 w - - 0 1", "4k3/8/3P4/8/8/8/8/4K3 w - - 0 1", "4k3/5p2/8/8/8/8/PP4P1/4K3 w - - 0 1"]:
    a, b = evaluate(e, f), evaluate(e, mirror(f))
    c = a["Complexity"]
    bad += c[1] != -b["Complexity"][1]; mg += c[0] != 0; nz += c[1] != 0
    rest = sum(v[1] for k, v in a.items() if isinstance(v, tuple) and k not in ("Complexity", "Total"))
    sign += rest * (rest + c[1]) < 0
check("mirror image has the negative value", bad == 0 and nz > 0, f"{nz} positions with a value")
check("endgame term only", mg == 0)
check("never changes the sign of the endgame sum", sign == 0, f"{sign} cases")
e.quit()
P
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-38"
finish
