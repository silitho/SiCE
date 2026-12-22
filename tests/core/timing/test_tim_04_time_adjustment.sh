#!/bin/bash
# TIM-04 less time for a stable best move (SPEC: SHOULD)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TIM-04  mean time per move, quiet and tactical positions"
py <<'P'
from uciclient import *
quiet = ["rnbqkb1r/ppp1pppp/5n2/3p4/3P4/5N2/PPP1PPPP/RNBQKB1R w KQkq - 2 3", "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3",
         "4k3/pp3ppp/8/8/8/8/PP3PPP/4K3 w - - 0 1", "r4rk1/pp3ppp/2p5/8/8/2P5/PP3PPP/R4RK1 w - - 0 1", "2kr3r/ppp2ppp/8/8/8/8/PPP2PPP/2KR3R w - - 0 1",
         "rnbqk2r/ppp1bppp/4pn2/3p4/2PP4/2N2N2/PP2PPPP/R1BQKB1R w KQkq - 4 5"]
e = Engine()
def mean(fens):
    t = 0
    for f in fens:
        e.send("ucinewgame"); t += e.go("fen " + f, "wtime 20000 btime 20000")[0]
    return t / len(fens)
a, b = mean(quiet), mean(wac(12))
text = f"quiet {a:.0f} ms, tactical {b:.0f} ms"
if a < b: check("quiet positions take less time", True, text)
else: skip("SHOULD requirement, only a hint: " + text)
e.quit()
P
finish
