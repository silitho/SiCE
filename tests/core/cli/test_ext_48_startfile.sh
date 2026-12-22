#!/bin/bash
# EXT-48 startup file sice.ini
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-48"
cp "$ENGINE" "$TMP/sice"; S="$TMP/sice"
hash() { printf 'uci\n' | "$@" 2>&1 | sed -nE 's/^option name Hash type spin default ([0-9]+) .*/\1/p'; }
printf '; comment\n# comment\n\nHash = 32\nsetoption name MultiPV value 3\nFoo = 1\n' > "$TMP/sice.ini"
eq "Hash = 32 next to the program" "$(hash "$S")" "32"
has "setoption line" "$(printf 'uci\n' | "$S")" 'option name MultiPV type spin default 3 '
eq "--hash 64 wins" "$(hash "$S" --hash 64)" "64"
eq "--no-ini" "$(hash "$S" --no-ini)" "64"
has "--no-ini: MultiPV" "$(printf 'uci\n' | "$S" --no-ini)" 'option name MultiPV type spin default 1 '
has "unknown option: warning with line number" "$(printf 'uci\n' | "$S" 2>&1)" '^info string warning: .*sice\.ini line 6: '
hasnt "--version does not read the file" "$("$S" --version 2>&1)" 'warning'
section "EXT-48  --config"
echo 'Hash = 48' > "$TMP/my.ini"
eq "--config instead of sice.ini" "$(hash "$S" --config "$TMP/my.ini")" "48"
hasnt "sice.ini is not read then" "$(printf 'uci\n' | "$S" --config "$TMP/my.ini" 2>&1)" 'warning'
"$S" --config "$TMP/gibtsnicht.ini" < /dev/null > /dev/null 2>"$TMP/err"; eq "missing file: exit code" "$?" "2"
has "missing file: message" "$(cat "$TMP/err")" '^error: cannot read config file '
"$S" --config < /dev/null > /dev/null 2>"$TMP/err"; eq "missing value: exit code" "$?" "2"
has "missing value: message" "$(cat "$TMP/err")" '^error: missing value for --config'
finish
