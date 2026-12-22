#!/bin/bash
# EXT-77 option Dynamism: one weight for mobility, king safety, threats and space (FR-153)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-77"
eq "bench with the default" "$(nodes "$(sice --option Dynamism=100 bench)")" "$BENCH_NODES"
n="$(nodes "$(sice --option Dynamism=150 bench)")"
ok "bench with 150: other node count ($n)" test -n "$n" -a "$n" != "$BENCH_NODES"
printf 'setoption name Dynamism value 150\n' > "$TMP/dyn.txt"
printf 'setoption name OwnAttack value 110\n' > "$TMP/other.txt"
py "$TMP" <<'P'
import sys
from uciclient import *
FEN = "2rr3k/pp3pp1/1nnqbN1p/3pN3/2pP4/2P3Q1/PPB4P/R4RK1 w - - 0 1"
DYNAMIC = ("Mobility", "King safety", "Threats", "Space")
e = Engine(std=False); e.send("uci"); _, _, ls = e.wait("^uciok"); e.quit()
check("option", "option name Dynamism type spin default 100 min 0 max 200" in ls)

def terms(e, value, fen=FEN):
    e.option("Dynamism", value); return evaluate(e, fen)
def table(t):
    """{term: (mg, eg)} without the totals"""
    return {k: v[:2] for k, v in t.items() if isinstance(v, tuple)}

e = Engine({"Space": 100})
default = evaluate(e, FEN); t = {v: terms(e, v) for v in (0, 50, 100, 150, 200)}
check("100 is the default", t[100] == default)
a, b, c = (table(t[v]) for v in (0, 100, 200))
check("the four terms are listed and not 0 with 100", all(k in b and any(b[k]) for k in DYNAMIC), {k: b.get(k) for k in DYNAMIC})
for k in DYNAMIC:
    check(f"{k}: 0 with 0", a.get(k) == (0, 0), a.get(k))
    check(f"{k}: twice as much with 200", c.get(k) == tuple(2 * x for x in b[k]), (b[k], c.get(k)))
    for v in (50, 150):   # a side's parts may be rounded on their own
        got = table(t[v])[k]; check(f"{k}: {v} % with {v}", all(abs(g - x * v / 100) <= 2 for g, x in zip(got, b[k])), (b[k], got))
static = [k for k in b if k not in DYNAMIC + ("Complexity",)]
check(f"the other {len(static)} terms stay the same", len(static) >= 6 and all(x[k] == b[k] for x in (a, c) for k in static), static)

# On top of the Rodent weights
e.option("OwnAttack", 150); e.option("PiecePressure", 150)
b, c = table(terms(e, 100)), table(terms(e, 200))
check("other weights changed: still twice as much with 200", all(c[k] == tuple(2 * x for x in b[k]) for k in DYNAMIC), ({k: b[k] for k in DYNAMIC}, {k: c[k] for k in DYNAMIC}))
e.quit()

e = Engine(); fens = wac(300)
for v in (0, 50, 200):
    e.option("Dynamism", v); bad = []
    for f in fens:
        x, y = evaluate(e, f), evaluate(e, mirror(f))
        if x.get("stm") is None or x["stm"] != y.get("stm") or x["white"] != -y["white"]: bad.append(f)
    check(f"Dynamism {v}: colour symmetry in {len(fens)} positions", len(fens) == 300 and not bad, bad[:3] or "")
e.quit()

e = Engine(); d = evaluate(e, FEN); want = terms(e, 150); e.option("Dynamism", 100)
check("150 changes the evaluation", want != d)
e.option("PersonalityFile", sys.argv[1] + "/dyn.txt"); check("profile with Dynamism 150 takes effect", evaluate(e, FEN) == want)
e.option("PersonalityFile", "<empty>"); check("PersonalityFile <empty>: default values again", evaluate(e, FEN) == d)
e.option("PersonalityFile", sys.argv[1] + "/other.txt"); other = evaluate(e, FEN); e.option("PersonalityFile", "<empty>")
e.option("Dynamism", 150); e.option("PersonalityFile", sys.argv[1] + "/other.txt")
check("a profile without Dynamism sets it back to 100", evaluate(e, FEN) == other)
e.quit()
P
finish
