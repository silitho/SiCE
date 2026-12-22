#!/bin/bash
# TIM-01 fixed limits, UCI-05
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-01"
py <<'P'
import time
from uciclient import *
e = Engine()
for d in (1, 6, 12):
    _, _, l = e.go("startpos", f"depth {d}")
    check(f"depth {d}: last info depth", value(infos(l)[-1], "depth") == str(d))
for n in (10000, 200000):
    e.send("ucinewgame")
    _, _, l = e.go("startpos", f"nodes {n}")
    got = int(value(infos(l)[-1], "nodes"))
    check(f"nodes {n}: at most 1 % more", 0 < got <= n * 1.01, got)
for t in (300, 1000, 2000):
    ms, _, _ = e.go("startpos", f"movetime {t}")
    check(f"movetime {t}: +- 50 ms", ms and abs(ms - t) <= 50, f"{ms:.0f} ms")
ms, move, l = e.go("fen 7k/8/5K2/8/8/8/8/R7 w - - 0 1", "mate 2", 20)
check("mate 2: the search ends with a mate in 2 or less", move is not None and value(infos(l)[-1], "mate") in ("1", "2"), move)
e.ready(); e.send("position startpos"); e.send("go infinite")
check("infinite: no bestmove within 3 s", e.wait("^bestmove", 3)[1] is None)
e.send("stop"); check("infinite: bestmove after stop", e.wait("^bestmove", 2)[1] is not None)
e.quit()
P
finish
