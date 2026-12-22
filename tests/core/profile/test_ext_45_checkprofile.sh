#!/bin/bash
# EXT-45 checkprofile
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-45  three problems"
printf 'setoption name PawnShieldd value 5\nsetoption name Contempt value 9999\nfoo bar\n' > "$TMP/bad.txt"
out="$(sice checkprofile "$TMP/bad.txt" 2>&1)"; rc=$?
eq "exit code" "$rc" "1"
eq "messages with a line number" "$(printf '%s\n' "$out" | grep -cE '^info string checkprofile: line [123]: ')" "3"
has "suggestion PawnShield" "$out" 'line 1: .*PawnShieldd.*PawnShield([^d]|$)'
has "range of Contempt" "$out" 'line 2: .*Contempt.*-500.*500'
has "count" "$out" 'checkprofile: .*3 problem'
section "EXT-45  profile without problems"
echo 'setoption name PawnValueMg value 100' > "$TMP/good.txt"
out="$(sice checkprofile "$TMP/good.txt" 2>&1)"; rc=$?
eq "exit code" "$rc" "0"
has "no problems" "$out" '^info string checkprofile: no problems$'
has "UCI mode" "$(uci "checkprofile $TMP/good.txt")" 'checkprofile: no problems$'
has "console mode" "$(con new "checkprofile $TMP/good.txt")" 'checkprofile: no problems$'
eq "nothing is loaded" "$(values "$(uci "checkprofile $TMP/good.txt" eval)")" "$DEFAULT_VALUES"
finish
