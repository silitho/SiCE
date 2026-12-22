#!/bin/bash
# ARG-04 --profile
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-04"
echo 'setoption name PawnValueMg value 120' > "$TMP/p.txt"
eq "PawnValueMg 120" "$(values "$(sice --profile "$TMP/p.txt" eval)" | cut -c1-6)" "P 120/"
out="$(sice --profile /gibtsnicht.txt eval 2>&1)"; rc=$?
has "missing file" "$out" '^info string error: personality file not found: /gibtsnicht.txt$'
eq "SiCE goes on" "$rc $(values "$out")" "0 $DEFAULT_VALUES"
finish
