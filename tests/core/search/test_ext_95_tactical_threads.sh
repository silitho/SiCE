#!/bin/bash
# EXT-95 option Tactical Threads (FR-178)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"
T="setoption name Tactical Threads value"

section "EXT-95"
has "option Tactical Threads" "$(uci)" '^option name Tactical Threads type spin default 0 min 0 max 255$'
has "300 is out of range" "$(uci "$T 300")" '^info string warning: Tactical Threads out of range, set to 255$'
hasnt "0 and 255 are accepted" "$(uci "$T 0" "$T 255")" '^info string (warning|error)'
for v in 0 3 255; do eq "bench with $v" "$(nodes "$(sice --option "Tactical Threads=$v" bench)")" "$BENCH_NODES"; done
py <<'P'
from uciclient import *
def search(fen, options):                                    # a new process each time: nodes and move of depth 12
    e = Engine(options); _, move, ls = e.go("fen " + fen, "depth 12", 120); e.quit()
    return (value(infos(ls)[-1], "nodes"), move) if move and infos(ls) else None
fens = ["rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"] + wac(300)[10::75]
for mode in ("false", "true"):
    pairs = [[search(f, {"Tactical Mode": mode, "Tactical Threads": n}) for n in (0, 3)] for f in fens]
    check(f"1 thread, Tactical Mode {mode}: same nodes and move with 0 and 3, {len(fens)} positions", all(a and a == b for a, b in pairs), pairs)

# EXT-03: the threads vote, the last line belongs to the move that is played
def vote(options, fens, title):
    e = Engine(options); bad = []
    for f in fens:
        e.send("ucinewgame"); _, move, ls = e.go("fen " + f, "movetime 1000", 30); i = infos(ls)
        if not move or not i or i[-1].split(" pv ")[1].split()[0] != move: bad.append((f, move, i[-1:]))
    alive = e.ready(); e.quit()
    check(f"{title}: the last line begins with bestmove, {len(fens)} positions", alive and not bad, bad[:2] or "")
fens = wac(300)[5::30]
vote({"Threads": 4, "Tactical Threads": 3}, fens, "4 threads, 3 of them tactical")
vote({"Threads": 4, "Tactical Threads": 255}, fens[:3], "4 threads, value 255")
vote({"Threads": 4, "Tactical Threads": 3, "Tactical Mode": "true"}, fens[:3], "4 threads, Tactical Mode")
vote({"Threads": 4, "Tactical Threads": 3, "Use MCTS": "true"}, fens[:3], "4 threads, Use MCTS")
P
finish
