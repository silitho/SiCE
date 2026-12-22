#!/bin/bash
# UCI-05 to UCI-09, UCI-12, UCI-13, UCI-02 and OPT-03 during a search
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "UCI-05  go"
eq "searchmoves a2a3" "$(best "$(uci "position startpos" "go depth 4 searchmoves a2a3")")" "a2a3"

section "UCI-06  exactly one legal bestmove (Anhang A and B)"
while IFS= read -r pos; do
    c960=false; case "$pos" in *HFhf*|*HBhb*) c960=true ;; esac
    out="$(uci "setoption name UCI_Chess960 value $c960" "position fen $pos" "divide 1" "go depth 4")"
    m="$(best "$out")"
    if [ "$(printf '%s\n' "$out" | grep -c '^bestmove')" = 1 ] && printf '%s\n' "$out" | grep -q "^$m: 1"; then pass "$m in $pos"
    else fail "bestmove '$m' in $pos" "$out"; fi
done <<'T'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1
r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1
8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1
r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1
rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8
r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10
bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9
1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1
6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1
8/8/8/8/8/5k2/q7/7K w - - 0 1
7k/8/5K2/8/8/8/8/R7 w - - 0 1
8/8/8/8/3k4/8/8/K6R w - - 99 120
8/8/8/4k3/8/8/8/4K2N w - - 0 1
8/8/8/8/8/8/k7/4K2Q w - - 0 1
8/8/8/8/8/8/k7/4K2R w - - 88 100
T

section "UCI-09, DRW-04  no legal move"
out="$(uci "position fen R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1" "go depth 5")"
has "B3 mate score" "$out" '^info depth 0 score mate 0'
eq "B3 bestmove" "$(best "$out")" "0000"
out="$(uci "position fen 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1" "go depth 5")"
has "B4 stalemate score" "$out" '^info depth 0 score cp 0'
eq "B4 bestmove" "$(best "$out")" "0000"

section "UCI-13  mate scores"
out="$(uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1" "go depth 5")"
eq "B1" "$(score "$out") $(best "$out")" "mate 1 a1a8"
out="$(uci "position fen 8/8/8/8/8/5k2/q7/7K w - - 0 1" "go depth 5")"
eq "B2" "$(score "$out") $(best "$out")" "mate -1 h1g1"

section "UCI-02, UCI-07, UCI-08, UCI-12, OPT-03  live search"
py <<'P'
import time
from uciclient import *
e = Engine()
e.send("position startpos"); e.send("go infinite"); time.sleep(0.3)
t0 = e.send("isready"); t, line, _ = e.wait("^readyok", 5)
check("UCI-02: readyok within 100 ms during the search", line and (t - t0) * 1000 <= 100, f"{(t-t0)*1000:.1f} ms" if line else "none")
check("UCI-02: the search goes on", e.wait("^info depth", 10)[1] is not None)
e.send("stop"); e.wait("^bestmove", 5)
for threads, limit in ((1, 50), (4, 100)):
    e.option("Threads", threads); e.ready()
    worst = 0
    for pos in ["startpos"] + ["fen " + f for f in wac(5)]:
        e.send("position " + pos); e.send("go infinite"); time.sleep(0.4)
        t0 = e.send("stop"); t, line, _ = e.wait("^bestmove", 5)
        worst = max(worst, (t - t0) * 1000 if line else 9999)
    check(f"UCI-07: bestmove within {limit} ms after stop, Threads {threads}", worst <= limit, f"worst {worst:.1f} ms")
e.option("Threads", 1); e.ready()

e.send("position startpos"); e.send("go ponder wtime 10000 btime 10000")
check("UCI-08: no bestmove before ponderhit", e.wait("^bestmove", 3)[1] is None)
t0 = e.send("ponderhit"); t, line, _ = e.wait("^bestmove", 10)
check("UCI-08: bestmove within the limit of TIM-02 (2000 ms) after ponderhit", line and (t - t0) * 1000 <= 2050, f"{(t-t0)*1000:.0f} ms" if line else "none")

_, move, lines = e.go("startpos", "depth 14")
inf = infos(lines)
keys = "depth seldepth multipv score nodes nps hashfull tbhits time pv".split()
full = [l for l in inf if "bound" not in l]
check("UCI-12: all fields in every line", inf and all(k in l.split() for l in inf for k in keys))
check("UCI-12: one completed line for each depth 1 to 14", sorted({int(value(l, "depth")) for l in full}) == list(range(1, 15)))
check("UCI-12: seldepth >= depth", all(int(value(l, "seldepth")) >= int(value(l, "depth")) for l in full))
n = [int(value(l, "nodes")) for l in inf]
check("UCI-12: nodes never fall", n == sorted(n))
check("UCI-12: hashfull 0 to 1000", all(0 <= int(value(l, "hashfull")) <= 1000 for l in inf))
check("UCI-12: last pv starts with bestmove", value(inf[-1], "pv") == move, move)

e.send("position startpos"); e.send("go infinite"); time.sleep(0.2)
e.option("Hash", 32); e.option("Threads", 2); e.send("stop")
check("OPT-03: Hash and Threads set during a search", e.wait("^bestmove", 5)[1] is not None and e.ready())
check("OPT-03: next search works", e.go("startpos", "depth 6")[1] not in (None, "0000"))
e.quit()
P

finish
