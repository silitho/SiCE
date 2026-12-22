#!/bin/bash
# EXT-11 simulated thinking time
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-11"
py "$DATA" <<'P'
import sys
from uciclient import *
CLOCK = "wtime 30000 btime 30000"
LIMIT = {"UCI_LimitStrength": "true", "UCI_Elo": 2400}
def go(pos, go, **o):
    e = Engine({**LIMIT, **o}); r = e.go(pos, go); e.quit(); return r

e = Engine(); e.send("uci"); _, _, ls = e.wait("^uciok"); e.quit()
check("option", "option name SimulateThinkingTime type check default true" in ls)
a, m, _ = go(B2, CLOCK)
check("one legal move, Elo 2400: more than 300 ms", m == "h1g1" and a > 300, f"{a:.0f} ms")
check("not longer than the hard limit (TIM-02)", a <= 6000, f"{a:.0f} ms")
b, _, _ = go(B2, CLOCK)
check("same RandomSeed, same waiting time", abs(a - b) <= 50, f"{a:.0f} and {b:.0f} ms")
t = [go(B2, CLOCK, RandomSeed=s)[0] for s in (2, 3, 4)]
check("other RandomSeed: the share changes", max(t + [a]) - min(t + [a]) > 50, " ".join(f"{x:.0f}" for x in t))
ms, m, _ = go(B2, CLOCK, SimulateThinkingTime="false")
check("SimulateThinkingTime false: at once", m == "h1g1" and ms <= 50, f"{ms:.0f} ms")
ms, m, _ = go(B2, CLOCK, UCI_LimitStrength="false")
check("without strength limit: at once", m == "h1g1" and ms <= 50, f"{ms:.0f} ms")
for g in ("depth 1", "nodes 100"):
    ms, _, _ = go(B2, g); check(f"go {g}: no waiting", ms <= 50, f"{ms:.0f} ms")
ms, _, _ = go("startpos", "movetime 300"); check("go movetime 300: unchanged", 250 <= ms <= 350, f"{ms:.0f} ms")

e = Engine(LIMIT); e.ready(); e.send("position " + B2); e.send("go " + CLOCK)
t, l, _ = e.wait("^bestmove", 0.2); check("nothing in the first 200 ms", l is None, l)
t0 = e.send("stop"); t, l, _ = e.wait("^bestmove", 5)
check("stop: bestmove within 100 ms", (l or "").startswith("bestmove h1g1") and (t - t0) <= 0.1, f"{(t - t0) * 1000:.1f} ms" if t else l); e.quit()

book = {"MainBookFile": sys.argv[1] + "/book_e4.bin", "OwnBook": "true"}
ms, m, _ = go("startpos", CLOCK, **book); check("book move waits too", m == "e2e4" and ms > 300, f"{ms:.0f} ms")
ms, m, _ = go("startpos", CLOCK, SimulateThinkingTime="false", **book); check("book move without simulation: at once", m == "e2e4" and ms <= 50, f"{ms:.0f} ms")
P
finish
