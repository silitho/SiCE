#!/bin/bash
# EXT-18 built-in bitbases
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-18"
py <<'P'
from uciclient import *
e = Engine({"Bitbases": "true"})
def s(fen, go="depth 18"):
    for _ in range(40):   # the tables are built in the background: wait for the first hits of a short search
        e.send("ucinewgame")
        if int(value(infos(e.go("fen " + fen, "depth 6")[2])[-1], "tbhits") or 0) > 0: break
        e.go("fen " + fen, "movetime 300")
    e.send("ucinewgame")
    return infos(e.go("fen " + fen, go)[2])[-1]
l = s("8/8/8/8/8/4k3/4P3/4K3 w - - 0 1"); check("KPvK draw: score cp 0", " score cp 0 " in l, l)
l = s("4k3/8/4K3/4P3/8/8/8/8 w - - 0 1"); m = re.search(r"score (cp|mate) (-?\d+)", l)
check("KPvK won: more than 1000 cp", m and int(m[2]) > (1000 if m[1] == "cp" else 0), m and m[0])
check("tbhits counts the hits", value(l, "tbhits") and int(value(l, "tbhits")) > 0, l)
for name, fen in (("KRvK", "8/8/8/4k3/8/8/8/R3K3 w - - 0 1"), ("KQvK", "8/8/8/4k3/8/8/8/Q3K3 w - - 0 1"), ("KPvK", "4k3/8/4K3/4P3/8/8/8/8 w - - 0 1")):
    e.send("ucinewgame"); moves = []; end = None
    while len(moves) < 160:
        _, m, _ = e.go("fen " + fen + (" moves " + " ".join(moves) if moves else ""), "movetime 40")
        if m in (None, "(none)", "0000"): break
        moves.append(m)
    e.send("eval"); e.send("d"); e.ready()
    ls = e.go("fen " + fen + " moves " + " ".join(moves), "depth 1")[2]
    check(f"{name}: self-play ends with mate", any("score mate 0" in x for x in ls), f"{len(moves)} half moves, {ls[-2:]}")
e.quit()
P
eq "bench unchanged" "$(nodes "$(sice bench)")" "$BENCH_NODES"
skip "comparison of all material up to 4 pieces with the Syzygy WDL tables: no test yet"
finish
