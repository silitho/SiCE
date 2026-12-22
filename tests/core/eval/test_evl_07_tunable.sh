#!/bin/bash
# EVL-07 every evaluation parameter works by setoption and by profile
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-07  each evaluated parameter of the Rodent profiles in profiles/"
py "$PROJECT_DIR" "$TMP" <<'P'
import glob, sys
from uciclient import *
root, tmp = sys.argv[1:]
names = set()
for p in glob.glob(root + "/profiles/*.txt"):
    for l in open(p, encoding="latin-1"):
        m = re.match(r"^\s*setoption name (.+?) value", l)
        if m: names.add(m.group(1))
e = Engine(std=False); e.send("uci"); _, _, lines = e.wait("^uciok")
opts = {}
for l in lines:
    m = re.match(r"^option name (.+) type spin default (-?\d+) min (-?\d+) max (-?\d+)$", l)
    if m: opts[m.group(1)] = tuple(map(int, m.groups()[1:]))
not_eval = {"Contempt", "SlowMover", "Selectivity", "SearchSkill", "BookFilter", "NpsLimit", "EvalBlur", "UCI_Elo", "PawnStructure"}
names = sorted(n for n in names if n in opts and n not in not_eval)
fens = wac(300) + ["6k1/5pbp/6p1/8/8/6P1/5PBP/5BK1 w - - 0 1", "4k3/8/8/8/8/8/PPPPPPPP/2B1KB2 w - - 0 1",
        "rnbq1rk1/pppnp1bp/3p4/3Pp1p1/2P1Pp2/2N2P2/PP2B1PP/R1BQNRK1 w - - 0 11"]  # pawn chain against the king
def sums():
    out = []
    for f in fens:
        t = evaluate(e, f); out.append((t.get("white"), t.get("values")))
    return out
base = sums(); none = []; noprof = []
for n in names:
    d, lo, hi = opts[n]
    v = hi if hi != d else lo
    e.option(n, v)
    s = sums(); e.option(n, d)
    if s == base: none.append(n)
    open(tmp + "/p.txt", "w").write(f"setoption name {n} value {v}\n")
    e.option("PersonalityFile", tmp + "/p.txt")
    if sums() != s: noprof.append(n)
    e.option("PersonalityFile", "<empty>")
check("setoption changes eval for every parameter", len(names) > 40 and not none, f"{len(names)} parameters" + (", no effect: " + " ".join(none) if none else ""))
check("a profile has the same effect", not noprof, " ".join(noprof))
check("defaults are back at the end", sums() == base)
e.quit()
P
finish
