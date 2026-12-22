#!/bin/bash
# EXT-12 the hash can be saved and loaded as soon as bestmove was sent, also on a busy computer
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-12 directly after bestmove"
py "$TMP" <<'P'
import sys
from uciclient import *
POS = "fen " + wac(2)[1]
busy = [Engine() for _ in range(os.cpu_count() or 4)]      # one searching process per processor
for b in busy: b.send("position startpos"); b.send("go infinite")
e = Engine({"Hash File": sys.argv[1] + "/t.hash"})
N = 40; refused = 0
for i in range(N):
    e.send("ucinewgame"); e.go(POS, "depth 13", 60)
    e.send("setoption name Save Hash to File"); l = e.wait("^info string", 10)[1]
    refused += not (l or "").startswith("info string hash saved: ")
check("saving after bestmove is never refused", refused == 0, f"{refused} of {N} refused, last answer: {l}")
for b in busy: b.quit()
e.quit()
P
finish
