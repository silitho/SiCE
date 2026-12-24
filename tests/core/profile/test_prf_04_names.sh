#!/bin/bash
# PRF-04 names, PRF-03 unknown options
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-04"
printf 'setoption name PawnValue value 120\nsetoption name PawnValueEg value 140\n' > "$TMP/a.txt"
eq "PawnValue 120, then PawnValueEg 140" "$(values "$(uci "$PF $TMP/a.txt" eval)" | cut -c1-9)" "P 120/140"
printf 'setoption name PawnValueEg value 140\nsetoption name PawnValue value 120\n' > "$TMP/b.txt"
eq "the last line wins" "$(values "$(uci "$PF $TMP/b.txt" eval)" | cut -c1-9)" "P 120/120"
printf 'setoption name pawnvaluemg value 121\nSETOPTION NAME PAWNVALUEEG VALUE 141\n' > "$TMP/c.txt"
eq "upper and lower case" "$(values "$(uci "$PF $TMP/c.txt" eval)" | cut -c1-9)" "P 121/141"
section "PRF-03"
printf 'setoption name Foo value 1\nsetoption name GuideBookFile value /gibtsnicht.bin\nsetoption name PawnValueMg value 122\n' > "$TMP/d.txt"
eq "values after an unknown option still apply" "$(values "$(uci "$PF $TMP/d.txt" eval)" | cut -c1-9)" "P 122/120"
finish
