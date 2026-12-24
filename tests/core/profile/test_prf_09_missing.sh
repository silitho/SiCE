#!/bin/bash
# PRF-09, ERR-05 missing profile
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-09  missing file"
echo 'setoption name PawnValueMg value 90' > "$TMP/a.txt"
for p in /gibtsnicht/x.txt gibtsnicht.txt; do
    out="$(uci "$PF $TMP/a.txt" "$PF $p" eval isready)"
    has "message for $p" "$out" "^info string error: personality file not found: $p\$"
    eq "all values stay" "$(values "$out" | cut -c1-8)" "P 90/120"
    eq "still answers isready" "$(printf '%s\n' "$out" | tail -1)" "readyok"
done
finish
