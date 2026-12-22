#!/bin/bash
# EXT-28 datagen and gradient tuning
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

T="${SICE_TUNER:-$(dirname "$ENGINE")/tuner}"
section "EXT-28  datagen"
sice datagen "$TMP/d.epd" 10 depth 5 > "$TMP/o" 2>&1; eq "exit code" "$?" "0"
has "message" "$(cat "$TMP/o")" '^info string datagen: wrote .* games 10 positions [0-9]+ time [0-9]+ ms'
n="$(wc -l < "$TMP/d.epd" | tr -d ' ')"
eq "all $n lines have the format of TUN-01" "$(grep -cE '^[^ ]+ [wb] [^ ]+ [^ ]+ [0-9]+ [0-9]+ c9 "(1-0|0-1|1/2-1/2)";$' "$TMP/d.epd")" "$n"
sice datagen "$TMP/d2.epd" 10 depth 5 > /dev/null 2>&1
ok "the same seed gives the same file" cmp -s "$TMP/d.epd" "$TMP/d2.epd"
sice datagen "$TMP/x.epd" x > /dev/null 2>&1; eq "datagen d.epd x: exit code" "$?" "2"
section "EXT-28  tuner --method adagrad"
if [ ! -x "$T" ]; then skip "no tuner next to SiCE (cmake --build build --target tuner)"; finish; fi
out="$("$T" --data "$TMP/d.epd" --out "$TMP/t.txt" --method adagrad --iterations 3 2>&1)"; eq "exit code" "$?" "0"
b="$(printf '%s\n' "$out" | sed -nE 's/^Error before[^0-9]*([0-9.]+).*/\1/p')"; a="$(printf '%s\n' "$out" | sed -nE 's/^Error after[^0-9]*([0-9.]+).*/\1/p')"
ok "error after ($a) <= before ($b)" awk "BEGIN{exit !(\"$a\" != \"\" && $a+0 <= $b+0)}"
hasnt "result loads without warning" "$(uci "$PF $TMP/t.txt" isready)" 'info string (warning|error)'
"$T" --data "$TMP/d.epd" --out "$TMP/x.txt" --method foo > /dev/null 2>&1; eq "--method foo: exit code" "$?" "2"
finish
