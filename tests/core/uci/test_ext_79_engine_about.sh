#!/bin/bash
# EXT-79 option UCI_EngineAbout (FR-166)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-79"
about() { printf '%s\n' "$1" | grep 'UCI_EngineAbout'; }
out="$(printf '%s\n' uci quit | sice 2>&1)"
name="$(printf '%s\n' "$out" | sed -n 's/^id name //p')"
WANT="option name UCI_EngineAbout type string default $name by Silitho, license GPL-3, https://github.com/silitho/SiCE"
has "id name with the version" "$name" '^SiCE [0-9]+\.[0-9]+\.[0-9]+$'
eq "exactly one line, version as in id name" "$(about "$out")" "$WANT"

all="$(printf '%s\n' uci "setoption name UCI_EngineAbout value x" isready uci quit | sice 2>&1)"
eq "after setoption the same text" "$(about "$all")" "$WANT
$WANT"
eq "setoption: no message" "$(printf '%s\n' "$all" | awk '/^uciok/{n++; next} n == 1 && /^readyok/{exit} n == 1')" ""

out="$(printf '%s\n' uci quit | sice --option "UCI_EngineAbout=x" 2>&1)"
eq "--option: the same text" "$(about "$out")" "$WANT"
ok "--option: no other output" test "$out" = "$(printf '%s\n' uci quit | sice 2>&1)"

printf 'UCI_EngineAbout = x\nHash = 32\n' > "$TMP/a.ini"
out="$(printf '%s\n' uci quit | "$ENGINE" --config "$TMP/a.ini" 2>&1)"
eq "startup file: the same text" "$(about "$out")" "$WANT"
has "startup file: the other line counts" "$out" '^option name Hash type spin default 32 '
hasnt "startup file: no message" "$out" 'warning|error'

out="$(printf '%s\n' xboard "protover 2" quit | sice 2>&1)"
has "XBoard: features" "$out" '^feature done=1'; hasnt "XBoard: not listed" "$out" 'UCI_EngineAbout'
finish
