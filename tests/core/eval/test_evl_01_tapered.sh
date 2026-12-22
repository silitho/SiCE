#!/bin/bash
# EVL-01 tapered evaluation
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-01  blended = (Mg * phase + Eg * (24 - phase)) / 24"
py <<'P'
from uciclient import *
e = Engine()
bad = n = 0; phases = set()
for f in [None] + wac(100) + ["4k3/8/8/4n3/3Q4/8/8/4K3 w - - 0 1", "8/8/8/8/8/4k3/4P3/4K3 w - - 0 1"]:
    e.send("position fen " + f if f else "position startpos"); e.send("eval")
    _, _, lines = e.wait(r"^Eval \(side to move\)", 10)
    ph = [int(re.match(r"Phase: (\d+)/24", l).group(1)) for l in lines if l.startswith("Phase: ")]
    if len(ph) != 1:
        bad += 1; continue
    phases.add(ph[0])
    for l in lines:
        m = re.match(r"^\S.*?\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)$", l)
        if m:
            mg, eg, bl = map(int, m.groups()); n += 1
            if abs((mg * ph[0] + eg * (24 - ph[0])) / 24 - bl) > 1: bad += 1
check("each term shows Mg, Eg and the blended value", n > 1000 and bad == 0, f"{n} terms, {bad} wrong")
check("phases from opening to endgame seen", max(phases) == 24 and min(phases) <= 5, f"{min(phases)} to {max(phases)}")
e.quit()
P
finish
