#!/bin/bash
# TIM-04 less time for a stable best move, more for a changing one (SPEC: SHOULD)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-04"
# Whether the best move is stable is measured with a search to fixed depth, which does not use the clock.
# Then every position gets the same clock. Positions with a found mate are left out, TIM-07 ends those early.
py "$TESTS_DIR/validation/tournaments/openings/openings_500.epd" <<'P'
import sys
from uciclient import *
quiet = [" ".join(l.split(";")[0].split()[:4]) + " 0 1" for l in open(sys.argv[1])][::9]
tactical = wac(300)[::5]
e = Engine(); rows = []
for f in quiet + tactical:
    e.send("ucinewgame"); _, _, ls = e.go("fen " + f, "depth 12")
    ls = [l for l in infos(ls) if "bound" not in l]
    if any(" mate " in l for l in ls): continue
    first = {int(value(l, "depth")): l.split(" pv ")[1].split()[0] for l in ls}
    m = [first[d] for d in sorted(first) if d >= 5]
    e.send("ucinewgame"); t = e.go("fen " + f, "wtime 20000 btime 20000")[0]
    rows.append((len(set(m)) == 1, t))
e.quit()
def mean(sel):
    x = [t for same, t in rows if same == sel]; return sum(x) / len(x), len(x)
(a, n), (b, k) = mean(True), mean(False)
check("less time if the best move stays the same", n >= 20 and k >= 20 and a < b, f"stable {a:.0f} ms ({n} positions), changing {b:.0f} ms ({k})")
P
finish
