#!/bin/bash
# EVL-04 colour symmetry
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-04  WAC.001 to WAC.300 and their mirror images"
py <<'P'
from uciclient import *
e = Engine()
bad = []; fens = wac(300)
for f in fens:
    a, b = evaluate(e, f), evaluate(e, mirror(f))
    if a.get("stm") is None or a["stm"] != b.get("stm") or a["white"] != -b["white"]:
        bad.append(f)
check("same value from the side to move", not bad and len(fens) == 300, f"{len(fens)} positions, {len(bad)} differ")
for f in bad[:3]: print("differs:", f)
e.quit()
P
finish
