#!/bin/bash
# PRF-09 faulty lines
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-09  faulty lines are skipped with a warning"
printf 'this is no option line\nsetoption name PawnValueMg value abc\nsetoption name PawnValueEg\nsetoption name KnightValueMg value 300\n' > "$TMP/p.txt"
out="$(uci "$PF $TMP/p.txt" eval isready)"
ok "a warning for each of the three lines" test "$(printf '%s\n' "$out" | grep -c '^info string warning: ')" -ge 3
eq "the other lines apply" "$(values "$out")" "P 65/110 N 300/362 B 421/377 R 456/670 Q 1165/980"
eq "still answers isready" "$(printf '%s\n' "$out" | tail -1)" "readyok"
finish
