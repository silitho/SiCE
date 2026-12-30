#!/bin/bash
# EVL-05 pawn hash, material hash and eval cache must not change any evaluation: no stale values after a change of weights
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EVL-05"
# SiCE has no switch for the caches. A fresh process with empty caches is the reference for one that stays alive.
py <<'P'
from uciclient import *
fens = wac(40); fens += [mirror(f) for f in fens[:10]]
DEFAULTS = {}
e = Engine(); e.send("uci"); _, _, ls = e.wait("^uciok")
for l in ls:
    m = re.match(r"^option name (\S+) type spin default (-?\d+) ", l)
    if m: DEFAULTS[m[1]] = m[2]
e.quit()
STEPS = [                                                    # name, weights on top of the defaults
    ("pawn structure", {"IsolatedPawnMg": -80, "IsolatedPawnEg": -60, "DoubledPawnEg": -90, "BackwardPawnMg": -50}),
    ("pawn shield and storm", {"PawnShield": 300, "PawnStorm": 300, "PawnStructure": 30, "PassedPawns": 250}),
    ("material", {"PawnValueMg": 160, "KnightValueMg": 300, "BishopPairMg": 150, "KnightLikesClosed": 40}),
    ("piece-square tables", {"PrimaryPstStyle": 1, "SecondaryPstStyle": 0, "PrimaryPstWeight": 150}),
    ("back to the defaults", {}),
]
def read(x):                                                 # whole output of eval for every position
    out = []
    for f in fens:
        d = evaluate(x, f); d.pop("values", None); out.append(d)
    return out
def depth1(x):                                               # score of a one-ply search with an empty hash table
    out = []
    for f in fens:
        x.send("setoption name Clear Hash")
        _, _, ls = x.go("fen " + f, "depth 1")
        out.append(re.search(r"score (\S+ \S+)", infos(ls)[-1])[1])
    return out

warm = Engine(); before = read(warm); depth1(warm)
again = read(warm); check("same value after 50 other positions", again == before)
one = []
for f in fens[::5]:
    x = Engine(); one.append(evaluate(x, f)); x.quit()
for d in one: d.pop("values", None)
check("same value as in a fresh process for one position", one == before[::5], f"{sum(a != b for a, b in zip(one, before[::5]))} differ")
current = {}
for name, weights in STEPS:
    for n in current:
        if n not in weights: warm.option(n, DEFAULTS[n])
    for n, v in weights.items(): warm.option(n, v)
    current = weights
    fresh = Engine(weights); want = read(fresh); wantd = depth1(fresh); fresh.quit()
    got = read(warm)
    n = sum(a != b for a, b in zip(want, before))
    if weights: check(f"{name}: the weights change the evaluation", n >= 20, f"{n} of {len(fens)} positions")
    bad = [(f, a.get("stm"), b.get("stm")) for f, a, b in zip(fens, got, want) if a != b]
    check(f"{name}: eval as in a fresh process", not bad, f"{len(bad)} of {len(fens)} differ, {bad[:2]}")
    gotd = depth1(warm)
    # The search of the warm process keeps its move ordering history, which can move a few scores by a few cp,
    # also without any change of weights (up to 2 of 50 in the second to fifth pass, ME-480).
    # ucinewgame would reset it, but perhaps the caches too. Stale entries would change at least 20 scores.
    bad = [(f, a, b) for f, a, b in zip(fens, gotd, wantd) if a != b]
    small = all(a.split()[0] == b.split()[0] == "cp" and abs(int(a.split()[1]) - int(b.split()[1])) <= 5 for _, a, b in bad)
    check(f"{name}: search to depth 1 as in a fresh process", len(bad) <= 6 and small, f"{len(bad)} of {len(fens)} differ, {bad[:2]}")

# a profile and back (PRF-02, PRF-10)
prof = Engine({"PersonalityFile": "tal.txt"}); want = read(prof); prof.quit()
warm.option("PersonalityFile", "tal.txt"); got = read(warm)
check("profile tal.txt: eval as in a fresh process", got == want and got != before)
warm.option("PersonalityFile", "<empty>")
check("profile unloaded: eval as at the start", read(warm) == before)
warm.quit()
P
finish
