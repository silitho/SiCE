#!/bin/bash
# EXT-17 reduced output
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-17"
MR="setoption name Minimal Reporting value"
# "depth first-pv-move" of all info lines with a pv
lines() { printf '%s\n' "$1" | awk '/^info depth .* pv /{for(i=1;i<NF;i++) if($i=="pv"){print $3,$(i+1); break}}'; }
depths() { lines "$1" | awk '{print $1}' | sort -nu | tr '\n' ' ' | sed 's/ $//'; }
strip() { printf '%s\n' "$1" | grep -E '^(info depth|bestmove)' | sed -E 's/ nps [0-9]+//; s/ time [0-9]+//'; }

has "option Minimal Reporting" "$(uci)" '^option name Minimal Reporting type spin default 0 min 0 max 100$'
plain="$(uci "position startpos" "go depth 12")"
out="$(uci "$MR 0" "position startpos" "go depth 12")"
eq "0: depths" "$(depths "$out")" "1 2 3 4 5 6 7 8 9 10 11 12"
if [ "$(strip "$out")" = "$(strip "$plain")" ]; then pass "0: output unchanged"; else fail "0: output unchanged" "$out"; fi
eq "10: bench unchanged" "$(nodes "$(sice --option "Minimal Reporting=10" bench)")" "$BENCH_NODES"

out="$(uci "$MR 10" "position startpos" "go depth 12")"
eq "10, depth 12: only depth 10 to 12" "$(depths "$out")" "10 11 12"
eq "10, depth 12: no other info depth line" "$(printf '%s\n' "$out" | awk '/^info depth/ && $3<10' | wc -l | tr -d ' ')" 0
eq "10, depth 12: same move" "$(best "$out")" "$(best "$plain")"
eq "10, depth 12: last line starts with bestmove" "$(lines "$out" | tail -1)" "12 $(best "$out")"

out="$(uci "$MR 10" "position startpos" "go depth 6")"
eq "10, depth 6: exactly one line, starts with bestmove" "$(lines "$out")" "6 $(best "$out")"

out="$(uci "$MR 100" "position startpos" "go movetime 2500")"
eq "100, 2.5 s: exactly one pv line" "$(lines "$out" | wc -l | tr -d ' ')" 1
hasnt "100, 2.5 s: no currmove" "$out" 'currmove'
has "0, 2.5 s: currmove (comparison)" "$(uci "position startpos" "go movetime 2500")" 'currmove'

out="$(uci "$MR 30" "position startpos" "go movetime 300")"
eq "30, 300 ms: exactly one pv line" "$(lines "$out" | wc -l | tr -d ' ')" 1
eq "30, 300 ms: first move is bestmove" "$(lines "$out" | awk '{print $2}')" "$(best "$out")"

out="$(uci "setoption name Use MCTS value true" "$MR 100" "position startpos" "go movetime 2500")"
eq "MCTS, 100: exactly one pv line" "$(lines "$out" | wc -l | tr -d ' ')" 1
eq "MCTS, 100: first move is bestmove" "$(lines "$out" | awk '{print $2}')" "$(best "$out")"
finish
