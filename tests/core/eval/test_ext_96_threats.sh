#!/bin/bash
# EXT-96 six more threat terms (ME-309)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-96  parameters"
hasnt "uci does not list them" "$(uci uci)" "name TH_"
ALL=""
for t in HANG SAFEP PUSH QATT MINOR RESTR; do for p in MG EG; do
    n="TH_${t}_$p"; ALL="$ALL,$n"
    hasnt "$n: -100 and 200 are accepted" "$(uci "setoption name $n value -100" "setoption name $n value 200")" "warning|error"
    has "$n: -101 is out of range" "$(uci "setoption name $n value -101")" "warning: $n out of range"
    has "$n: 201 is out of range" "$(uci "setoption name $n value 201")" "warning: $n out of range"
done; done
TUNER="${SICE_TUNER:-$(dirname "$ENGINE")/tuner}"
if [ -x "$TUNER" ]; then
    printf '%s\n' 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 4 4 c9 "1-0";' '2rr3k/pp3pp1/1nnqbN1p/3pN3/2pP4/2P3Q1/PPB4P/R4RK1 w - - 0 1 c9 "1/2-1/2";' > "$TMP/r.epd"
    "$TUNER" --data "$TMP/r.epd" --out "$TMP/r.txt" --iterations 1 --params "${ALL#,}" > "$TMP/log" 2>&1
    eq "tuner --params: exit code" "$?" 0
    eq "tuner --params: the profile has all twelve" "$(grep -cE 'TH_(HANG|SAFEP|PUSH|QATT|MINOR|RESTR)_[ME]G ' "$TMP/r.txt")" 12
else skip "tuner --params: no tuner next to the program"; fi

section "EXT-96  evaluation"
py <<'P'
from uciclient import *
TERMS = ("HANG", "SAFEP", "PUSH", "QATT", "MINOR", "RESTR")
STD = ((5, 24), (56, -17), (28, 10), (20, 22), (10, 18), (7, -5))
ZERO = ((0, 0),) * 6
DIAG, LINE = ((1, 1), (1, -1), (-1, 1), (-1, -1)), ((1, 0), (-1, 0), (0, 1), (0, -1))
KNIGHT = ((1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1))
SQUARES = [(f, r) for f in range(8) for r in range(8)]

def board(fen):                                              # {(file, rank): piece}, rank 0 = first rank
    b = {}
    for r, row in enumerate(fen.split()[0].split("/")):
        f = 0
        for c in row:
            if c.isdigit(): f += int(c)
            else: b[f, 7 - r] = c; f += 1
    return b
def slide(b, s, dirs):
    out = set()
    for df, dr in dirs:
        f, r = s[0] + df, s[1] + dr
        while 0 <= f < 8 and 0 <= r < 8:
            out.add((f, r))
            if (f, r) in b: break
            f += df; r += dr
    return out
def steps(s, moves): return {(s[0] + a, s[1] + c) for a, c in moves} & set(SQUARES)
def attacks(b, s):
    p = b[s]; k = p.lower()
    if k == "p": return steps(s, ((-1, 1), (1, 1)) if p == "P" else ((-1, -1), (1, -1)))
    if k == "n": return steps(s, KNIGHT)
    if k == "k": return steps(s, DIAG + LINE)
    return slide(b, s, {"b": DIAG, "r": LINE, "q": DIAG + LINE}[k])

def count(b, white):                                         # how often each term counts for one side
    mine = {s: p.lower() for s, p in b.items() if p.isupper() == white}
    foe = {s: p.lower() for s, p in b.items() if p.isupper() != white}
    att = {s: attacks(b, s) for s in b}
    def times(side): return {q: sum(q in att[s] for s in side) for q in SQUARES}
    us, them = times(mine), times(foe)
    by = lambda side, kinds: set().union(*(att[s] for s, k in side.items() if k in kinds))
    foe_pawn = by(foe, "p")
    strong = {q for q in SQUARES if q in foe_pawn or (them[q] >= 2 and us[q] < 2)}
    weak = {s for s, k in foe.items() if k != "k" and us[s] and s not in strong}
    safe = {q for q in SQUARES if not them[q] or us[q]}
    pieces = {s for s, k in foe.items() if k in "nbrq"}
    pawns = [s for s, k in mine.items() if k == "p"]
    hang = sum(not them[s] or (s in pieces and us[s] >= 2) for s in weak)
    safep = len(pieces & set().union(*(att[s] for s in pawns if s in safe)))
    up, first = (1, 1) if white else (-1, 6)
    targets = set()
    for f, r in pawns:
        if (f, r + up) in b: continue
        targets.add((f, r + up))
        if r == first and (f, r + 2 * up) not in b: targets.add((f, r + 2 * up))
    push = {(q[0] + d, q[1] + up) for q in targets if q in safe and q not in foe_pawn for d in (-1, 1)}
    queens = [s for s, k in foe.items() if k == "q"]
    qatt = 0
    if len(queens) == 1:
        ok = {q for q in SQUARES if q not in strong and us[q] >= 2 and q not in mine}
        qatt = len(ok & ((by(mine, "b") & slide(b, queens[0], DIAG)) | (by(mine, "r") & slide(b, queens[0], LINE))))
    minor = len({s for s, k in foe.items() if k in "nb"} & by(mine, "nb"))
    restr = sum(q not in strong and us[q] > 0 and them[q] > 0 for q in SQUARES)
    return hang, safep, len(pieces & push), qatt, minor, restr
def features(fen):
    b = board(fen); return [x - y for x, y in zip(count(b, True), count(b, False))]

e = Engine()
now = {}
def setup(v):
    for t, pair in zip(TERMS, v):
        for p, x in zip(("MG", "EG"), pair):
            if now.get((t, p)) != x: e.option(f"TH_{t}_{p}", x); now[t, p] = x
def table(v, fens):
    setup(v); return [evaluate(e, f) for f in fens]
DEPENDENT = ("Threats", "Complexity", "Total", "white", "stm", "scale")
def rest(t): return {k: v for k, v in t.items() if k not in DEPENDENT}

fens = [f for f in wac(300)] + [mirror(f) for f in wac(40)] + [
    "4k3/8/8/4n3/3Q4/8/8/4K3 w - - 0 1", "4k3/3p4/8/4P3/2n1b3/8/3P4/4K3 w - - 0 1", "q3k2q/8/8/8/3B4/2B5/8/R3K2R w - - 0 1",
    "4k3/8/2n1n3/8/3P4/8/3P4/4K3 w - - 0 1", "4k3/2p1p3/8/1N1N1N2/8/8/8/4K3 b - - 0 1", "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"]
feat = [features(f) for f in fens]
zero = table(ZERO, fens)

def formula(title, v, base=None):
    base = base or zero; bad = []; moved = 0
    for f, c, z, t in zip(fens, feat, base, table(v, fens)):
        want = tuple(sum(a * x[i] for a, x in zip(c, v)) for i in (0, 1)); moved += any(want)
        got = tuple(t["Threats"][i] - z["Threats"][i] for i in (0, 1))
        if got != want or rest(t) != rest(z): bad.append((f, want, got))
    check(f"{title}: formula of the SPEC, {len(fens)} positions", moved > 20 and not bad, f"{moved} changed, {len(bad)} differ {bad[:3] or ''}")
for i, n in enumerate(TERMS):
    formula(f"TH_{n} alone", tuple((37, -23) if i == j else (0, 0) for j in range(6)))
formula("all six, standard values", STD)

e.option("PiecePressure", 0); base = table(ZERO, fens)
check("PiecePressure 0: the threats of EXT-34 are off", all(t["Threats"][:2] == (0, 0) for t in base))
formula("PiecePressure has no effect on them", STD, base)
e.option("Dynamism", 0)
check("Dynamism 0 switches them off", all(t["Threats"][:2] == (0, 0) for t in table(STD, fens)))
e.option("Dynamism", 200)
double = [tuple(2 * sum(a * x[i] for a, x in zip(c, STD)) for i in (0, 1)) for c in feat]
check("Dynamism 200 doubles them", [t["Threats"][:2] for t in table(STD, fens)] == double)
e.option("Dynamism", 100); e.option("PiecePressure", 100)

e2 = Engine()                                                # nothing set: the standard values
default = [evaluate(e2, f) for f in fens]; e2.quit()
e.quit(); e = Engine(); now.clear()
check("standard values are 5/24, 56/-17, 28/10, 20/22, 10/18, 7/-5", table(STD, fens) == default)
bad = [f for f, t in zip(fens, default) if evaluate(e, mirror(f))["stm"] != t["stm"]]
check("symmetric in mirrored positions (EVL-04)", not bad, str(bad[:3]))
e.quit()
P
finish
