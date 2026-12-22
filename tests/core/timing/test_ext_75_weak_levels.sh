#!/bin/bash
# EXT-75 thinking time of weak levels: with a node limit SiCE stops near the planned time. Needs a quiet machine.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-75"
eq "bench" "$(nodes "$(sice bench)")" "$BENCH_NODES"
py <<'P'
from uciclient import *
TRIES = 3
def times(e, go, pos="startpos"):
    """ms until bestmove, each time as in a new game"""
    out = []
    for _ in range(TRIES):
        e.send("ucinewgame"); t, best, _ = e.go(pos, go); out.append(round(t) if best else None)
    return out
for elo in (800, 1200):
    for human in ("true", "false"):
        e = Engine({"UCI_LimitStrength": "true", "UCI_Elo": elo, "HumanErrors": human}); what = f"UCI_Elo {elo}, HumanErrors {human}"
        for clock, limit in ((5000, 420), (30000, 2300)):
            t = times(e, f"wtime {clock} btime {clock}")
            check(f"{what}, {clock // 1000} s left: at most {limit} ms", None not in t and max(t) <= limit, t)
        t = times(e, "movetime 1000"); check(f"{what}, movetime 1000: 1000 ms ± 50 ms", None not in t and all(950 <= x <= 1050 for x in t), t)
        e.quit()
# The same through the option NpsLimit itself, and with Black to move.
e = Engine({"NpsLimit": 40})
t = times(e, "wtime 5000 btime 5000"); check("NpsLimit 40, 5 s left: at most 420 ms", None not in t and max(t) <= 420, t)
t = times(e, "wtime 60000 btime 5000", "startpos moves e2e4"); check("NpsLimit 40, Black has 5 s: at most 420 ms", None not in t and max(t) <= 420, t)
e.quit()
P
finish
