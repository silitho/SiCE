#!/bin/bash
# EXT-09 Monte Carlo tree search
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
MCTS="setoption name Use MCTS value true"

section "EXT-09"
out="$(uci)"
has "option Use MCTS" "$out" '^option name Use MCTS type check default false$'
has "option MCTS Explore" "$out" '^option name MCTS Explore type spin default 4 min 0 max 1000$'
has "option MCTS Hash" "$out" '^option name MCTS Hash type spin default 64 min 1 max 4096$'
eq "without Use MCTS: bench unchanged" "$(nodes "$(sice --option "MCTS Explore=100" --option "MCTS Hash=8" bench)")" "$BENCH_NODES"
eq "B3: bestmove 0000" "$(best "$(uci "$MCTS" "position fen R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1" "go movetime 300")")" 0000
out="$(uci "$MCTS" "position fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" "go movetime 1000")"
eq "mate in 1: score" "$(score "$out")" "mate 1"; eq "mate in 1: move" "$(best "$out")" a1a8
out="$(uci "$MCTS" "position startpos" "go nodes 20000")"
eq "go nodes 20000" "$(info_val "$out" nodes)" 20000
eq "last pv starts with bestmove" "$(info_val "$out" pv)" "$(best "$out")"
out="$(uci "$MCTS" "setoption name Threads value 4" "position startpos" "go nodes 20000")"
eq "Threads 4 has no effect" "$(info_val "$out" nodes) $(best "$out")" "20000 $(best "$(uci "$MCTS" "position startpos" "go nodes 20000")")"
out="$(uci "$MCTS" "setoption name MultiPV value 3" "position startpos" "go nodes 20000")"
eq "MultiPV 3: lines 1 2 3" "$(printf '%s\n' "$out" | grep -oE ' multipv [0-9]+' | awk '{print $2}' | sort -u | tr '\n' ' ')" "1 2 3 "
eq "MultiPV 3: three different moves" "$(printf '%s\n' "$out" | grep ' multipv ' | tail -3 | awk '{for(i=1;i<NF;i++) if($i=="pv") print $(i+1)}' | sort -u | wc -l | tr -d ' ')" 3
eq "searchmoves" "$(best "$(uci "$MCTS" "position startpos" "go nodes 5000 searchmoves a2a3")")" a2a3
out="$(uci "$MCTS" "position startpos" "go depth 4")"
d="$(info_val "$out" depth)"; n="$(last_info "$out" | sed 's/.* pv //' | wc -w | tr -d ' ')"
ok "go depth 4 ends with a main line of 4 half moves or more ($n)" test "$n" -ge 4
eq "depth is the length of the main line" "$d" "$n"
out="$(uci "$MCTS" "setoption name MCTS Hash value 1" "position startpos" "go movetime 1500")"
has "tree memory full: normal end" "$out" '^bestmove [a-h][1-8][a-h][1-8]'
py <<'P'
from uciclient import *
e = Engine({"Use MCTS": "true"})
e.send("position startpos"); e.send("go infinite"); _, l, ls = e.wait("^bestmove", 2.5)
check("go infinite: no bestmove before stop", l is None, l)
check("about one info line per second", 1 <= len(infos(ls)) <= 6, len(infos(ls)))
t0 = e.send("stop"); t, l, _ = e.wait("^bestmove", 5); check("stop: bestmove", l, l)
ms, m, _ = e.go("startpos", "movetime 500"); check("movetime 500", ms and 450 <= ms <= 550, f"{ms:.0f} ms")
ms, m, _ = e.go("startpos", "wtime 5000 btime 5000"); check("clock: at most 1/5 of the time (TIM-02)", ms and ms <= 1000, f"{ms:.0f} ms")
e.ready(); e.send("position startpos moves e2e4"); e.send("go ponder wtime 5000 btime 5000")
_, l, _ = e.wait("^bestmove", 1.5); check("ponder: no bestmove before ponderhit", l is None, l)
t0 = e.send("ponderhit"); t, l, _ = e.wait("^bestmove", 5); check("ponderhit: bestmove", l and t - t0 <= 1.05, l)
e.quit()
P
finish
