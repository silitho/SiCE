#!/bin/bash
# EXT-10 Minimum Thinking Time and nodestime
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-10"
py <<'P'
from uciclient import *
GAME = "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8".split()
e = Engine()
e.send("uci"); _, _, ls = e.wait("^uciok")
check("option Minimum Thinking Time", "option name Minimum Thinking Time type spin default 20 min 0 max 5000" in ls)
check("option nodestime", "option name nodestime type spin default 0 min 0 max 10000" in ls)

# every position several times: a too short search showed up only now and then (ME-210)
e.option("Minimum Thinking Time", 500); t = []
for r in range(3):
    for pos in ["startpos moves " + " ".join(GAME[:i]) for i in range(2, 17, 2)]:
        e.send("ucinewgame"); ms, m, ls = e.go(pos, "wtime 3000 btime 3000 movestogo 40")
        t.append(ms if ms is not None else 0)
check("Minimum Thinking Time 500: at least 499 ms", min(t) >= 499, f"{len(t)} searches, shortest {min(t):.1f} ms")
e.option("Minimum Thinking Time", 0); e.send("ucinewgame")
ms, _, _ = e.go("startpos", "wtime 3000 btime 3000 movestogo 40")
check("comparison: with 0 the same clock takes less", ms is not None and ms < 400, f"{ms:.0f} ms")

e.option("Minimum Thinking Time", 5000); e.option("Move Overhead", 500); e.send("ucinewgame")
# SiCE uses exactly 1500 ms here and the way to this script adds up to about 1 ms, so the median of five counts
t = sorted(e.go("startpos", "wtime 2000 btime 2000")[0] or 1e9 for _ in range(5))
check("TIM-05 still holds: median at most 1500 ms (tolerance of the measurement 1 ms)", t[2] <= 1501, " ".join(f"{x:.1f}" for x in t))
check("TIM-05 still holds: no search over 1550 ms", t[-1] <= 1550, f"{t[-1]:.1f} ms")
e.option("Move Overhead", 50)
ms, m, _ = e.go(B2, "wtime 60000 btime 60000"); check("one legal move: at once (TIM-06)", m == "h1g1" and ms <= 50, f"{ms:.0f} ms")
ms, m, _ = e.go(B1, "wtime 60000 btime 60000"); check("stable mate: at once (TIM-07)", m == "a1a8" and ms <= 500, f"{ms:.0f} ms")
e.quit()

def run(nt, go):
    e = Engine({"nodestime": nt}); ms, m, ls = e.go("startpos", go, 60); e.quit()
    return int(value(infos(ls)[-1], "nodes")), m, ms, int(value(infos(ls)[-1], "time"))
a, b = run(500, "wtime 10000 btime 10000"), run(500, "wtime 10000 btime 10000")
check("nodestime 500: two runs, same nodes and move", a[:2] == b[:2], f"{a[:2]} {b[:2]}")
c = run(50, "wtime 10000 btime 10000")
check("nodestime 50: fewer nodes than 500", c[0] < a[0], f"{c[0]} and {a[0]}")
check("nodestime: time shows real time", abs(a[3] - a[2]) <= 50, f"time {a[3]}, measured {a[2]:.0f} ms")
d = run(1, "movetime 400"); check("nodestime 1: movetime 400 unchanged", 350 <= d[2] <= 450, f"{d[2]:.0f} ms")
d = run(1, "depth 9"); f = run(0, "depth 9"); check("nodestime 1: depth 9 unchanged", d[:2] == f[:2], d[:2])
P
finish
