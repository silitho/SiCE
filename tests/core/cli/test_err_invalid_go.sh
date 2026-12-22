#!/bin/bash
# Invalid go parameters (no own ID in the SPEC, robustness as in ERR-07)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SiCE stays usable after invalid go parameters"
for g in "go depth abc" "go depth -1" "go movetime x" "go nodes" "go wtime" "go searchmoves e2e5" "go foo depth 2"; do
    py "$g" <<'P'
import sys
from uciclient import *
e = Engine()
e.send("position startpos"); e.send(sys.argv[1]); e.wait("^bestmove", 0.5)
e.send("stop"); e.ready()
_, move, _ = e.go("startpos", "depth 3", 10)
check(f"'{sys.argv[1]}', then go depth 3", move is not None and e.quit() == 0, move)
P
done
finish
