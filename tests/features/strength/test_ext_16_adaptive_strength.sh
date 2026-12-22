#!/bin/bash
# EXT-16 adaptive playing strength
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-16"
eq "without UCI_LimitStrength: bench unchanged" "$(nodes "$(sice --option "Adaptive Strength=true" bench)")" "$BENCH_NODES"
py <<'P'
from uciclient import *
WIN, LOSS = "fen 4k3/8/8/8/8/8/PPPP4/QQQ1K3 w - - 0 1", "fen qqq1k3/pppp4/8/8/8/8/8/4K3 w - - 0 1"
R = re.compile(r"^info string adaptive strength: score (-?\d+) elo (\d+) \(offset ([+-]?\d+)\)$")
ON = {"UCI_LimitStrength": "true", "UCI_Elo": 2000, "Adaptive Strength": "true"}

def near(r):
    """elo = UCI_Elo + offset, apart from the random spread of up to 25 (STR-02)"""
    return abs(r[1] - 2000 - r[2]) <= 25

def go(e, pos, g="movetime 200"):
    """(score, elo, offset) of the message for this move or None. The SPEC does not say when the message
    comes. SiCE prints it with the next go, so a go depth 1 follows, which does not count itself."""
    _, _, ls = e.go(pos, g); _, _, more = e.go(pos, "depth 1")
    f = [R.match(l) for l in ls + more if "adaptive strength" in l]
    return tuple(int(x) for x in f[-1].groups()) if f and f[-1] else ("?" if f else None)

e = Engine(); e.send("uci"); _, _, ls = e.wait("^uciok"); e.quit()
check("option", "option name Adaptive Strength type check default false" in ls)
e = Engine({**ON, "Adaptive Strength": "false"}); r = go(e, WIN); check("off: no message", r is None, r); e.quit()
e = Engine({**ON, "UCI_LimitStrength": "false"}); r = go(e, WIN); check("without UCI_LimitStrength: no message", r is None, r); e.quit()

e = Engine(ON); r = [go(e, WIN) for _ in range(12)]; g = [x for x in r if isinstance(x, tuple)]
check("winning: first offset -50, elo 1950", r[0] and r[0][2] == -50 and near(r[0]), r[0])
check("winning: 50 less per move down to -600", [x[2] for x in g] == [-50 * i for i in range(1, 13)], [x[2] for x in g])
check("elo = UCI_Elo + offset, score > 150", g and all(near(x) and x[0] > 150 for x in g))
r = go(e, WIN); check("not below -600", r is None or r[2] == -600, r)
e.send("ucinewgame"); r = go(e, LOSS); check("after ucinewgame UCI_Elo again, losing: +50", r and r[2] == 50 and near(r), r)
r = [go(e, LOSS) for _ in range(2)]; check("losing: rises further", [x and x[2] for x in r] == [100, 150] and all(near(x) for x in r), r)
r = go(e, "startpos"); check("even position: 25 back towards 0", r and r[2] == 125, r)
for g in ("depth 4", "nodes 500"):
    r = go(e, WIN, g); check(f"go {g} does not count", r is None, r)
e.ready(); e.send("position " + WIN); e.send("go infinite"); time.sleep(0.3); e.send("stop"); e.wait("^bestmove", 5)
e.send("isready"); _, _, ls = e.wait("^readyok", 5); check("go infinite does not count", not any("adaptive" in l for l in ls))
r = go(e, WIN, "wtime 5000 btime 5000"); check("a move with a clock counts", r and r[2] == 75, r)
e.option("Adaptive Strength", "false"); e.option("Adaptive Strength", "true")
r = go(e, WIN); check("switching the option resets the offset", r and r[2] == -50, r)
e.quit()
for elo, pos in ((800, WIN), (2800, LOSS)):
    e = Engine({**ON, "UCI_Elo": elo}); r = go(e, pos); check(f"UCI_Elo {elo}: the elo stays within 800 to 2800", r is None or 800 <= r[1] <= 2800, r); e.quit()
P
finish
