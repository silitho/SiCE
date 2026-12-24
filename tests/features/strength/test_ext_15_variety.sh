#!/bin/bash
# EXT-15 Variety
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
V="setoption name Variety value"

section "EXT-15"
has "option Variety" "$(uci)" '^option name Variety type spin default 0 min 0 max 100$'
eq "0: bench unchanged" "$(nodes "$(sice --option Variety=0 bench)")" "$BENCH_NODES"
# m <seed> <variety> <go...> : "move nodes"
m() { local out; out="$(uci "setoption name RandomSeed value $1" "$V $2" ucinewgame "position startpos" "$3")"; echo "$(best "$out") $(info_val "$out" nodes)"; }
zero=""; thirty=""
for s in 1 2 3 4 5 6 7 8; do zero="$zero $(m $s 0 "go depth 12")"; r="$(m $s 30 "go depth 12")"; thirty="$thirty ${r% *}"; [ $s = 3 ] && third="$r"; done
eq "0: the same move and nodes with every RandomSeed" "$(echo $zero | xargs -n2 echo | sort -u | wc -l | tr -d ' ')" 1
moves="$(echo $thirty | tr ' ' '\n' | sort -u)"
ok "30: at least two different moves ($(echo $moves))" test "$(echo "$moves" | wc -l)" -ge 2
eq "30: same RandomSeed, same move and nodes" "$(m 3 30 "go depth 12")" "$third"
for x in $moves; do
    sc="$(score "$(uci "position startpos moves $x" "go depth 12")")"
    case "$sc" in cp*) ok "$x loses no material (opponent: $sc)" test "${sc#cp }" -lt 80 ;; *) fail "$x: score $sc" ;; esac
done
out="$(uci "$V 100" "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1" "go depth 6")"
eq "mate stays: B1 with 100" "$(score "$out") $(best "$out")" "mate 1 a1a8"
a="$(uci "setoption name Use MCTS value true" "position startpos" "go nodes 5000")"; b="$(uci "setoption name Use MCTS value true" "$V 100" "position startpos" "go nodes 5000")"
eq "no effect with MCTS" "$(best "$b") $(score "$b")" "$(best "$a") $(score "$a")"
finish
