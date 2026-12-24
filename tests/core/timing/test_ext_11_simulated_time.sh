#!/bin/bash
# EXT-11 simulated thinking time, spread by the difficulty of the move (FR-168)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-11"
py "$DATA" <<'P'
import sys
from uciclient import *
CLOCK = "wtime 30000 btime 30000"; LONG = "wtime 180000 btime 180000"
LIMIT = {"UCI_LimitStrength": "true", "UCI_Elo": 2400}
def go(pos, go, **o):
    e = Engine({**LIMIT, **o}); r = e.go(pos, go); e.quit(); return r

e = Engine(); e.send("uci"); _, _, ls = e.wait("^uciok"); e.quit()
check("option", "option name SimulateThinkingTime type check default true" in ls)
a, m, _ = go(B2, CLOCK)
# the target time is about 1 s here and about 6 s with LONG
check("one legal move, Elo 2400: 100 to 350 ms", m == "h1g1" and 100 <= a <= 350, f"{a:.0f} ms")
b, _, _ = go(B2, CLOCK)
check("same RandomSeed, same waiting time", abs(a - b) <= 50, f"{a:.0f} and {b:.0f} ms")
t = [go(B2, CLOCK, RandomSeed=s)[0] for s in range(2, 9)]
check("other RandomSeed: the share changes", max(t + [a]) - min(t + [a]) > 50, " ".join(f"{x:.0f}" for x in t))
check("always between 100 and 350 ms", all(100 <= x <= 350 for x in t))
ms, _, _ = go(B2, CLOCK, **{"Minimum Thinking Time": 800}); check("not below Minimum Thinking Time 800", 795 <= ms <= 900, f"{ms:.0f} ms")
ms, m, _ = go(B2, CLOCK, SimulateThinkingTime="false")
check("SimulateThinkingTime false: at once", m == "h1g1" and ms <= 50, f"{ms:.0f} ms")
ms, m, _ = go(B2, CLOCK, UCI_LimitStrength="false")
check("without strength limit: at once", m == "h1g1" and ms <= 50, f"{ms:.0f} ms")
for g in ("depth 1", "nodes 100"):
    ms, _, _ = go(B2, g); check(f"go {g}: no waiting", ms <= 50, f"{ms:.0f} ms")
# a fixed depth or node count beats the clock (depth since 0.3.73); the clock alone still waits
for g in ("depth 1", "nodes 50"):
    ms, _, _ = go("startpos", f"{CLOCK} {g}"); check(f"clock and {g}: no waiting", ms <= 50, f"{ms:.0f} ms")
ms, _, _ = go("startpos", CLOCK); check("the clock alone: at least 400 ms", ms >= 400, f"{ms:.0f} ms")
ms, _, _ = go("startpos", "movetime 300"); check("go movetime 300: unchanged", 250 <= ms <= 350, f"{ms:.0f} ms")

e = Engine(LIMIT); e.ready(); e.send("position " + B2); e.send("go " + LONG)
t, l, _ = e.wait("^bestmove", 0.2); check("nothing in the first 200 ms", l is None, l)
t0 = e.send("stop"); t, l, _ = e.wait("^bestmove", 5)
check("stop: bestmove within 100 ms", (l or "").startswith("bestmove h1g1") and (t - t0) <= 0.1, f"{(t - t0) * 1000:.1f} ms" if t else l); e.quit()

# a clear recapture is fast, the same position without the capture before it is a normal move (at least 50 %)
ms, m, _ = go("startpos moves e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6", LONG, UCI_Elo=2000)
check("clear recapture: at most 60 % of the target time", m in ("d7c6", "b7c6") and ms <= 3700, f"{m}, {ms:.0f} ms")
n, m, _ = go("fen r1bqkbnr/1ppp1ppp/p1B5/4p3/4P3/5N2/PPPP1PPP/RNBQK2R b KQkq - 0 4", LONG, UCI_Elo=2000)
check("same position without the previous move: slower", n > ms and n >= 2700, f"{m}, {n:.0f} ms")

book = {"MainBookFile": sys.argv[1] + "/book_e4.bin", "OwnBook": "true"}
ms, m, _ = go("startpos", CLOCK, **book); check("book move waits too: 100 to 350 ms", m == "e2e4" and 100 <= ms <= 350, f"{ms:.0f} ms")
ms, m, _ = go("startpos", CLOCK, SimulateThinkingTime="false", **book); check("book move without simulation: at once", m == "e2e4" and ms <= 50, f"{ms:.0f} ms")
ms, m, _ = go("startpos", CLOCK + " depth 1", **book); check("book move with clock and depth 1: at once", m == "e2e4" and ms <= 50, f"{ms:.0f} ms")

# XBoard: sd sets the depth, the clock runs as well
def xb(*lines):
    x = Engine(std=False)
    for l in ("xboard", "protover 2", "option UCI_LimitStrength=1", "option UCI_Elo=2400", "new", "level 0 0:30 0", "time 3000", "otim 3000", *lines): x.send(l)
    x.send("ping 1"); x.wait("^pong 1", 5)
    t0 = x.send("go"); t, l, _ = x.wait("^move ", 10); x.quit()
    return (t - t0) * 1000 if l else 9999
a, b = xb("sd 1"), xb()
check("XBoard with sd 1: at once, without it SiCE waits", a <= 50 and b >= 400, f"{a:.0f} and {b:.0f} ms")
P
finish
