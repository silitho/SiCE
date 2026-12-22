#!/bin/bash
# EXT-07 option Personality without basic.ini (the list from basic.ini: features/syzygy/test_ext_42_rodent_options.sh)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-07"
D="$TMP/a"; mkdir -p "$D/profiles" "$TMP/b"; cp "$ENGINE" "$D/sice"; cp "$ENGINE" "$TMP/b/sice"
echo "setoption name PawnValueMg value 120" > "$D/profiles/a.txt"
printf '%s\n' "setoption name Personality value a" "setoption name PawnValueMg value 90" > "$D/profiles/B.txt"
echo "keine Profildatei" > "$D/profiles/c.md"
eng() { local d="$1"; shift; (cd "$TMP" && ENGINE="$d/sice" && uci "$@"); }
P="setoption name Personality value"

has "list, sorted without case, only *.txt" "$(eng "$D")" '^option name Personality type combo default <none> var <none> var a var B$'
has "no folder: only <none>" "$(eng "$TMP/b")" '^option name Personality type combo default <none> var <none>$'
v="$(values "$(eng "$D" "$P a" eval)")"
eq "a: values of the profile" "${v%% N *}" "P 120/110"
eq "same as PersonalityFile" "$v" "$(values "$(eng "$D" "$PF $D/profiles/a.txt" eval)")"
v="$(values "$(eng "$D" "$P a" "$P B" eval)")"
eq "B after a: Personality in a profile is ignored" "${v%% N *}" "P 90/110"
v="$(values "$(eng "$D" "$P a" "$P <none>" eval)")"
eq "<none> changes nothing" "${v%% N *}" "P 120/110"
out="$(eng "$D" "$P Gibtsnicht" eval)"
has "unknown name" "$out" '^info string error: invalid value for Personality$'
eq "unknown name: values unchanged" "$(values "$out")" "$DEFAULT_VALUES"
finish
