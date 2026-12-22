#!/bin/bash
# PRF-01 Rodent profile format
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-01  comments, blank lines, original files"
printf '; comment\n  ; indented comment\n# comment\n\nsetoption name PawnValueMg value 120\n; setoption name PawnValueEg value 1\nsetoption name KnightValueMg value 300\n' > "$TMP/p.txt"
out="$(uci "$PF $TMP/p.txt" eval)"
eq "values of the profile" "$(values "$out")" "P 120/110 N 300/362 B 421/377 R 456/670 Q 1165/980"
hasnt "no error or warning" "$out" 'info string (error|warning)'
printf 'setoption name PawnValueMg value 120\r\n' > "$TMP/crlf.txt"
eq "Windows line ends" "$(values "$(uci "$PF $TMP/crlf.txt" eval)")" "P 120/110 N 396/362 B 421/377 R 456/670 Q 1165/980"
bad=0; n=0
for f in "$PROJECT_DIR"/profiles/*.txt; do
    n=$((n + 1)); m="$(uci "$PF $f" isready | grep -E 'info string error')"
    [ -n "$m" ] && { bad=$((bad + 1)); echo "        $(basename "$f"): $m"; }
done
ok "all $n profiles in profiles/ load without an error" test "$bad" -eq 0 -a "$n" -gt 30
finish
