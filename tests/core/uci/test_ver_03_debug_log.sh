#!/bin/bash
# VER-03 Debug Log File, ERR-05 log file that cannot be written
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "VER-03"
L="$TMP/sice.log"
has "option" "$(uci)" '^option name Debug Log File type string default <empty>$'
IN=("position startpos moves e2e4" "go depth 5" "isready" "foo")
out="$(uci "setoption name Debug Log File value $L" "${IN[@]}")"
if [ ! -s "$L" ]; then fail "log file is written"; finish; fi
pass "log file is written"
bad="$(grep -vE '^[^<>]*[0-9]+[:.][0-9]+[^<>]*(>>|<<) ?' "$L")"
eq "every line has a time and a direction, other lines" "$(printf '%s' "$bad" | head -3)" ""
i="$(sed -nE 's/^[^<>]*>> ?//p' "$L")"; o="$(sed -nE 's/^[^<>]*<< ?//p' "$L")"
eq "all input after the option is logged, in order" "$(printf '%s\n' "$i" | grep -vE '^(setoption|quit)')" "$(printf '%s\n' "${IN[@]}")"
want="$(printf '%s\n' "$out" | sed '1,/^readyok/d')"
ok "output exists" test "$(printf '%s\n' "$want" | wc -l)" -gt 5
if [ "$(printf '%s\n' "$o" | tail -n "$(printf '%s\n' "$want" | wc -l | tr -d ' ')")" = "$want" ]; then pass "all output is logged, in order"; else fail "all output is logged, in order" "$o"; fi
n="$(wc -l < "$L")"
uci "setoption name Debug Log File value $L" "setoption name Debug Log File value <empty>" "go depth 3" >/dev/null
hasnt "<empty> ends the log" "$(tail -n +"$((n + 1))" "$L")" '(>> ?go depth 3|<< ?bestmove)'

section "ERR-05 log file"
out="$(uci "setoption name Debug Log File value $TMP/gibtsnicht/x.log" "position startpos" "go depth 5")"; rc=$?
eq "folder does not exist: exit code" "$rc" 0
has "folder does not exist: SiCE goes on" "$out" '^bestmove [a-h]'
ok "nothing was created" test ! -e "$TMP/gibtsnicht"
finish
