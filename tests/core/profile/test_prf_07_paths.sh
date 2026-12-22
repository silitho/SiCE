#!/bin/bash
# PRF-07 search path
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-07  absolute, working directory, profiles/ next to the program"
mkdir -p "$TMP/bin/profiles" "$TMP/work"
cp "$ENGINE" "$TMP/bin/sice"
v() { echo "setoption name PawnValueMg value $1"; }
v 101 > "$TMP/abs.txt"; v 102 > "$TMP/work/both.txt"; v 103 > "$TMP/bin/profiles/both.txt"; v 104 > "$TMP/bin/profiles/only.txt"
run() { (cd "$TMP/work" && printf '%s\n' uci "$PF $1" eval | "$TMP/bin/sice" --no-ini 2>&1); }
eq "absolute path" "$(values "$(run "$TMP/abs.txt")" | cut -c1-9)" "P 101/110"
eq "working directory before profiles/" "$(values "$(run both.txt)" | cut -c1-9)" "P 102/110"
eq "profiles/ next to the program" "$(values "$(run only.txt)" | cut -c1-9)" "P 104/110"
finish
