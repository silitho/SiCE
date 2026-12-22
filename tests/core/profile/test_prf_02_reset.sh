#!/bin/bash
# PRF-02 reset before loading
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-02"
echo 'setoption name PawnValueMg value 90' > "$TMP/a.txt"
echo 'setoption name KnightValueMg value 300' > "$TMP/b.txt"
eq "profile A" "$(values "$(uci "$PF $TMP/a.txt" eval)")" "P 90/110 N 396/362 B 421/377 R 456/670 Q 1165/980"
eq "profile A, then B: PawnValueMg is the default again" "$(values "$(uci "$PF $TMP/a.txt" "$PF $TMP/b.txt" eval)")" "P 65/110 N 300/362 B 421/377 R 456/670 Q 1165/980"
finish
