#!/bin/bash
# EXT-03 Lazy SMP: the last pv starts with bestmove; SRC-07 all threads are used
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "EXT-03  Threads 4, 10 positions"
py <<'P'
from uciclient import *
e = Engine({"Threads": 4, "Hash": 64}); bad = []
for n, fen in enumerate(wac(10), 1):
    e.send("ucinewgame"); _, m, l = e.go("fen " + fen, "movetime 500")
    pv = infos(l)[-1].split(" pv ")[1].split()[0]
    if pv != m: bad.append((n, pv, m))
check("last pv starts with bestmove in 10 of 10 positions", not bad, bad)
e.quit()
def nps(t):
    e = Engine({"Threads": t, "Hash": 256}); l = infos(e.go("startpos", "movetime 5000", 15)[2])[-1]; e.quit()
    return int(value(l, "nps"))
import os
if (os.cpu_count() or 1) < 4: skip("SRC-07: fewer than 4 cores")
else:
    a, b = nps(1), nps(4)
    check("SRC-07: nps with 4 threads at least 2.5 times as high", b >= 2.5 * a, f"{a} and {b}, factor {b / a:.2f}")
P
finish
