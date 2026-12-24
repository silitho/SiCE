#!/bin/bash
# PRF-02 reset before loading
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-02"
echo 'setoption name PawnValueMg value 90' > "$TMP/a.txt"
echo 'setoption name KnightValueMg value 300' > "$TMP/b.txt"
eq "profile A" "$(values "$(uci "$PF $TMP/a.txt" eval)")" "$(values_with P 90/120)"
eq "profile A, then B: PawnValueMg is the default again" "$(values "$(uci "$PF $TMP/a.txt" "$PF $TMP/b.txt" eval)")" "$(values_with N 300/383)"
finish
