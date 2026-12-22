#!/bin/bash
# TUN-01 to TUN-04 tuner
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

T="${SICE_TUNER:-$(dirname "$ENGINE")/tuner}"
section "TUN-01 to TUN-04"
if [ ! -x "$T" ]; then skip "no tuner next to SiCE (cmake --build build --target tuner)"; finish; fi
sice datagen "$TMP/a.epd" 30 depth 3 > /dev/null
{ head -500 "$TMP/a.epd"; head -500 "$TMP/a.epd"; } | head -1000 > "$TMP/d.epd"
eq "1000 lines are ready" "$(wc -l < "$TMP/d.epd" | tr -d ' ')" "1000"
{ cat "$TMP/d.epd"; echo 'kein fen c9 "1-0";'; echo 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 c9 "2-0";'; } > "$TMP/e.epd"
out="$("$T" --data "$TMP/e.epd" --out "$TMP/t.txt" --iterations 1 --params PawnValueMg,KnightValueMg 2>&1)"; eq "exit code" "$?" "0"
has "TUN-01: 1000 positions are read" "$out" '(^|[^0-9])1000([^0-9]|$)'
has "TUN-01: 2 faulty lines are reported" "$out" '(^|[^0-9])2 [a-z ]*(faulty|invalid|bad|skipped|malformed|line)|(faulty|invalid|bad|skipped|malformed)[a-z ]*:? *2([^0-9]|$)'
b="$(printf '%s\n' "$out" | sed -nE 's/^Error before[^0-9]*([0-9.]+).*/\1/p')"; a="$(printf '%s\n' "$out" | sed -nE 's/^Error after[^0-9]*([0-9.]+).*/\1/p')"
ok "TUN-02: error after ($a) <= before ($b)" awk "BEGIN{exit !(\"$a\" != \"\" && $a+0 <= $b+0)}"
has "TUN-03: lines of a Rodent profile" "$(cat "$TMP/t.txt")" '^setoption name PawnValueMg value [0-9]+'
hasnt "TUN-03: loads without warning" "$(uci "$PF $TMP/t.txt" isready)" 'info string (warning|error)'
"$T" --out "$TMP/x.txt" > "$TMP/o" 2>&1; rc=$?
ok "TUN-04: no --data: exit code $rc" test $rc -ne 0; ok "TUN-04: message" test -s "$TMP/o"
for o in --data --out --iterations --params; do has "TUN-04: --help shows $o" "$("$T" --help)" "$o"; done
finish
