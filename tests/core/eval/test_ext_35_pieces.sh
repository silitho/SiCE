#!/bin/bash
# EXT-35 piece terms and patterns
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-35"
out="$(sice eval)"
eq "Pieces in the start position" "$(term "$out" Pieces mg) $(term "$out" Pieces eg)" "0 0"
py <<'P'
from uciclient import *
e = Engine()
bad = nz = 0
for f in wac(249):
    a, b = evaluate(e, f), evaluate(e, mirror(f))
    for t in ("Pieces", "King safety"):
        if a[t][2] != -b[t][2]: bad += 1
    bad += a["white"] != -b["white"]
    nz += a["Pieces"][:2] != (0, 0)
check("249 positions and mirror images are equal except for the sign", bad == 0, f"{bad} differ, Pieces not 0 in {nz}")
e.quit()
P
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-35"
finish
