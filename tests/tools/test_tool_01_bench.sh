#!/bin/bash
# TOOL-01 bench
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "TOOL-01"
a="$(sice bench)"; b="$(sice bench)"
eq "known number of nodes (changes only with the search or the evaluation)" "$(nodes "$a")" "$BENCH_NODES"
eq "two runs, the same nodes" "$(nodes "$b")" "$(nodes "$a")"
ok "last three lines: Nodes, NPS, Time" test "$(printf '%s\n' "$a" | tail -3 | sed 's/:.*//' | tr '\n' ' ')" = "Nodes NPS Time "
ok "at least 30 positions" test "$(printf '%s\n' "$a" | grep -ciE '^position +[0-9]+|^[0-9]+/[0-9]+')" -ge 30
c="$(sice --threads 4 bench 6)"
has "Threads 4: note" "$c" '^Note: bench always searches with 1 thread'
eq "Threads 4: nodes as with 1 thread" "$(nodes "$c")" "$(nodes "$(sice bench 6)")"
finish
