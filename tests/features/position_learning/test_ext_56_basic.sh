#!/bin/bash
# EXT-56 position learning
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-56"
py "$TMP" <<'P'
import os, sys
from uciclient import *
def run(learn):
    f = f"{sys.argv[1]}/{learn}.lrn"; msgs = []
    e = Engine({"PositionLearning": learn, "PositionLearnFile": f})
    # White is better at first and clearly worse in the next own search
    for p in ("startpos moves e2e4 a7a6", "startpos moves e2e4 a7a6 d1g4 d7d5", "startpos moves e2e4 a7a6 d1g4 d7d5 g4e2 d5e4"):
        msgs += [l for l in e.go(p, "movetime 200")[2] if "position learning" in l]
    e.quit(); return f, msgs
f, m = run("true")
check("message", len(m) >= 1 and re.match(r"info string position learning: score fell from -?\d+ to -?\d+, position saved \(1 learned\)$", m[0]), m)
rows = open(f).read().splitlines() if os.path.exists(f) else []
check("one line per message in the file", len(rows) == len(m) > 0 and all(re.match(r"^(0x)?[0-9a-fA-F]+ \d+ -?\d+ \d+$", r) for r in rows), rows)
f, m = run("false"); check("PositionLearning false: no file, no message", not os.path.exists(f) and not m, m)
P
finish
