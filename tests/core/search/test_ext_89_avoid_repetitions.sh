#!/bin/bash
# EXT-89 option "Avoid Repetitions": no return to an earlier set-up of the winning side in the analysis (FR-180)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-89"
has "option" "$(uci)" '^option name Avoid Repetitions type check default false$'
eq "bench with the option" "$(nodes "$(sice --option "Avoid Repetitions=true" bench)")" "$BENCH_NODES"
py <<'P'
from uciclient import *
FENS = ["4k3/1p1n1p2/p1pPpPp1/P1P1P1Pp/1P5P/3BB3/4K3/8 w - - 0 1", "8/4k3/3bb3/1p5p/p1p1p1pP/P1PpPpP1/1P1N1P2/4K3 b - - 0 1"]
def board(fen):
    b = {}
    for r, row in enumerate(fen.split()[0].split("/")):
        f = 0
        for c in row:
            if c.isdigit(): f += int(c)
            else: b["abcdefgh"[f] + str(8 - r)] = c; f += 1
    return b
def returns(fen, pv):
    """moves of the side to move after which all its pieces stand as they did before in the variation"""
    b = board(fen); white = fen.split()[1] == "w"
    own = lambda: frozenset((s, p) for s, p in b.items() if p.isupper() == white)
    seen = {own()}; found = []
    for i, m in enumerate(pv):
        p = b.pop(m[:2]); reset = m[2:4] in b or p in "Pp"
        b[m[2:4]] = p if len(m) == 4 else (m[4].upper() if p == "P" else m[4])
        if reset: seen = {own()}
        elif i % 2 == 0:
            if own() in seen: found.append(f"{i // 2 + 1}. {m}")
            seen.add(own())
    return found
def run(fen, on, go, **more):
    e = Engine({"Avoid Repetitions": on, "Hash": 64, **more})
    _, bm, ls = e.go("fen " + fen, go, 120); e.quit()
    l = [x for x in infos(ls) if " pv " in x and "bound" not in x][-1]
    return re.sub(r" (nps|time|hashfull) \d+", "", l), bm, l.split(" pv ")[1].split(), int((re.search(r"score cp (-?\d+)", l) or [0, 0])[1])
for i, fen in enumerate(FENS):
    name = ("White", "Black")[i] + " wins"
    _, _, pv, cp = run(fen, "false", "nodes 5000000", UCI_AnalyseMode="true"); r = returns(fen, pv)
    check(f"{name}, option off: the variation returns to an earlier set-up", r, f"{len(pv)} half moves, {r[:3]}")
    _, _, pv, cp = run(fen, "true", "nodes 5000000", UCI_AnalyseMode="true"); r = returns(fen, pv)
    check(f"{name}, option on: no return", not r, f"{len(pv)} half moves" + (f", {r}" if r else ""))
    check(f"{name}, option on: still more than 500 cp", cp > 500, cp)
    check(f"{name}, without analysis the option changes nothing (depth 24)", run(fen, "false", "depth 24")[:2] == run(fen, "true", "depth 24")[:2])
    check(f"{name}, in the analysis it does (depth 24)", run(fen, "false", "depth 24", UCI_AnalyseMode="true")[:2] != run(fen, "true", "depth 24", UCI_AnalyseMode="true")[:2])
# go infinite counts as analysis without UCI_AnalyseMode
def infinite(on):
    e = Engine({"Avoid Repetitions": on, "Hash": 64}); e.send("position fen " + FENS[0]); e.send("go infinite")
    _, l, _ = e.wait(r"^info depth 24 .* pv ", 60); e.send("stop"); e.wait("^bestmove", 5); e.quit(); return re.sub(r" (nps|time|hashfull) \d+", "", l or "")
a, b = infinite("false"), infinite("true"); check("go infinite counts as analysis", a and b and a != b)
# nearly equal positions: no side is 150 cp better, so nothing changes
EVEN = "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
check("equal position: nothing changes in the analysis", run(EVEN, "false", "depth 12", UCI_AnalyseMode="true")[:2] == run(EVEN, "true", "depth 12", UCI_AnalyseMode="true")[:2])
mcts = [run(FENS[0], on, "nodes 20000", UCI_AnalyseMode="true", **{"Use MCTS": "true"})[:2] for on in ("false", "true")]
check("Use MCTS: no effect", mcts[0] == mcts[1])
P
finish
