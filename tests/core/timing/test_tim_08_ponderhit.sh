#!/bin/bash
# UCI-08 ponderhit (the file name says TIM-08, which is SlowMover)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "UCI-08"
py <<'P'
from uciclient import *
e = Engine()
for clock, lim in ((10000, 2000), (3000, 600)):
    e.send("ucinewgame"); e.ready()
    e.send("position startpos moves e2e4 e7e5"); e.send(f"go ponder wtime {clock} btime {clock}")
    check("no bestmove before ponderhit (2 s)", e.wait("^bestmove", 2)[1] is None)
    t0 = e.send("ponderhit"); t, line, _ = e.wait("^bestmove", 10)
    ms = (t - t0) * 1000 if line else 99999
    check(f"{clock} ms on the clock: bestmove at most {lim} ms after ponderhit (+ 50 ms)", ms <= lim + 50, f"{ms:.0f} ms")
e.send("position startpos"); e.send("go ponder wtime 10000 btime 10000")
e.wait("^info depth 5", 5); e.send("stop")
check("stop ends pondering", e.wait("^bestmove", 1)[1] is not None)
e.quit()
P
finish
