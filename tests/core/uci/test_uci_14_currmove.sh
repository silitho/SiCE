#!/bin/bash
# UCI-14 currmove output
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "UCI-14  currmove, 1 s after the start at the earliest"
py <<'P'
from uciclient import *
e = Engine()
e.ready(); e.send("position startpos")
t0 = e.send("go movetime 3000")
first = None; bad = 0
while True:
    t, line, _ = e.wait("^(info .*currmove |bestmove)", 10)
    if line is None or line.startswith("bestmove"):
        break
    first = first or t
    bad += not re.match(r"^info (depth [0-9]+ )?currmove [a-h][1-8][a-h][1-8][qrbn]? currmovenumber [1-9][0-9]*$", line)
check("currmove lines with go movetime 3000", first is not None)
check("format", first is not None and bad == 0, f"{bad} bad lines")
check("not before 1 s", first is not None and (first - t0) >= 0.99, f"{(first-t0)*1000:.0f} ms" if first else "")
_, _, lines = e.go("startpos", "movetime 500")
check("none in a short search", not any("currmove" in l for l in lines))
e.quit()
P
finish
