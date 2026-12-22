#!/bin/bash
# EXT-28 datagen and gradient tuning
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

T="${SICE_TUNER:-$(dirname "$ENGINE")/tuner}"
section "EXT-28  datagen"
sice datagen "$TMP/d.epd" 10 depth 5 > "$TMP/o" 2>&1; eq "exit code" "$?" "0"
has "message" "$(cat "$TMP/o")" '^info string datagen: wrote .* games 10 positions [0-9]+ time [0-9]+ ms'
n="$(wc -l < "$TMP/d.epd" | tr -d ' ')"
eq "all $n lines have the format of TUN-01 with ce" "$(grep -cE '^[^ ]+ [wb] [^ ]+ [^ ]+ [0-9]+ [0-9]+ c9 "(1-0|0-1|1/2-1/2)"; ce -?[0-9]+;$' "$TMP/d.epd")" "$n"
sice datagen "$TMP/d2.epd" 10 depth 5 > /dev/null 2>&1
ok "the same seed gives the same file" cmp -s "$TMP/d.epd" "$TMP/d2.epd"
sice datagen "$TMP/x.epd" x > /dev/null 2>&1; eq "datagen d.epd x: exit code" "$?" "2"
ok "scores of both signs" test "$(grep -c 'ce -' "$TMP/d.epd")" -gt 0 -a "$(grep -c 'ce [1-9]' "$TMP/d.epd")" -gt 0
section "EXT-28  tuner --method adagrad"
if [ ! -x "$T" ]; then skip "no tuner next to SiCE (cmake --build build --target tuner)"; finish; fi
out="$("$T" --data "$TMP/d.epd" --out "$TMP/t.txt" --method adagrad --iterations 3 2>&1)"; eq "exit code" "$?" "0"
b="$(printf '%s\n' "$out" | sed -nE 's/^Error before[^0-9]*([0-9.]+).*/\1/p')"; a="$(printf '%s\n' "$out" | sed -nE 's/^Error after[^0-9]*([0-9.]+).*/\1/p')"
ok "error after ($a) <= before ($b)" awk "BEGIN{exit !(\"$a\" != \"\" && $a+0 <= $b+0)}"
hasnt "result loads without warning" "$(uci "$PF $TMP/t.txt" isready)" 'info string (warning|error)'
"$T" --data "$TMP/d.epd" --out "$TMP/x.txt" --method foo > /dev/null 2>&1; eq "--method foo: exit code" "$?" "2"

section "EXT-28  tuner --lambda"
# tune <out> [options] : OUT, RC, before and after
tune() {
    local f="$1"; shift
    OUT="$("$T" --data "${D:-$TMP/d.epd}" --out "$f" --method adagrad --iterations 3 "$@" 2>&1)"; RC=$?
    b="$(printf '%s\n' "$OUT" | sed -nE 's/^Error before[^0-9]*([0-9.]+).*/\1/p')"; a="$(printf '%s\n' "$OUT" | sed -nE 's/^Error after[^0-9]*([0-9.]+).*/\1/p')"
}
params() { grep -i '^setoption' "$1"; }
b0="$b"
tune "$TMP/l5.txt" --lambda 0.5; eq "0.5: exit code" "$RC" 0
ok "0.5: error after ($a) <= before ($b)" awk "BEGIN{exit !(\"$a\" != \"\" && $a+0 <= $b+0)}"
ok "0.5: the target is another one than the game result (error before $b, $b0 without)" test -n "$b" -a "$b" != "$b0"
has "0.5: message" "$OUT" "^Target: .* $n of $n positions with a search score"
tune "$TMP/l1.txt" --lambda 1; eq "1: exit code" "$RC" 0
ok "parameters found" test "$(params "$TMP/t.txt" | wc -l)" -gt 50
params "$TMP/t.txt" > "$TMP/p0"; params "$TMP/l1.txt" > "$TMP/p1"; ok "1: the same parameters as without --lambda" cmp -s "$TMP/p0" "$TMP/p1"
tune "$TMP/m.txt" --lambda 0.5 --method local --iterations 1 --params PawnValueMg; eq "0.5 with --method local: exit code" "$RC" 0
for x in 1.5 -0.1 abc; do tune "$TMP/x.txt" --lambda $x; eq "$x: exit code" "$RC" 2; done
sed -E 's/ ce -?[0-9]+;$//' "$TMP/d.epd" > "$TMP/noce.epd"
D="$TMP/noce.epd"; tune "$TMP/x.txt" --lambda 0.5; eq "0.5 with data without ce: exit code" "$RC" 1
tune "$TMP/x.txt"; eq "data without ce, no --lambda: exit code" "$RC" 0
# 4 invalid scores and the highest valid one
{ cat "$TMP/noce.epd"; i=0; for v in abc 12x "" 32768 32767; do i=$((i + 1)); sed -n "${i}p" "$TMP/noce.epd" | sed "s/\$/ ce $v;/"; done; } > "$TMP/bad.epd"
D="$TMP/bad.epd"; tune "$TMP/x.txt" --lambda 0.5
has "invalid ce: 4 lines are counted as invalid" "$OUT" '(^|[^0-9])4 (invalid|bad|skipped|lines)|(invalid|skipped)[^0-9]*4([^0-9]|$)'
has "only the valid ce counts" "$OUT" "^Target: .* 1 of $((n + 1)) positions with a search score"
finish
