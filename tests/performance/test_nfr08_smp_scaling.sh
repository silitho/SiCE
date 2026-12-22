#!/bin/bash
# NFR-08 Lazy SMP scaling; the computer must be idle
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "NFR-08  Hash 256, startpos, go movetime 10000"
py <<'P'
import os
from uciclient import *
def nps(t):
    e = Engine({"Hash": 256, "Threads": t}); l = infos(e.go("startpos", "movetime 10000", 20)[2])[-1]; e.quit()
    return int(value(l, "nps"))
if (os.cpu_count() or 1) < 4: skip("fewer than 4 cores")
else:
    a, b = nps(1), nps(4)
    check("4 threads: nps at least 50 % higher", b >= 1.5 * a, f"{a} and {b}, factor {b / a:.2f}")
P
finish
