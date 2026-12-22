#!/bin/bash
# ERR-03 unknown option, ERR-04 invalid value
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ERR-03"
out="$(uci "setoption name Gibtsnicht value 1" isready)"
has "message" "$out" '^info string unknown option: Gibtsnicht$'
eq "still answers isready" "$(printf '%s\n' "$out" | tail -1)" "readyok"
has "EXT-32: DeltaMargin is unknown" "$(uci "setoption name DeltaMargin value 200")" '^info string unknown option: DeltaMargin$'
section "ERR-04  the value stays"
out="$(uci "setoption name MultiPV value 2" "setoption name MultiPV value abc" "position startpos" "go depth 2")"
has "spin with text" "$out" '^info string error: invalid value for MultiPV'
has "MultiPV is still 2" "$out" 'multipv 2 '
hasnt "not 3" "$out" 'multipv 3 '
has "check with text" "$(uci "setoption name OwnBook value vielleicht")" '^info string error: invalid value for OwnBook'
has "combo with an unknown name" "$(uci "setoption name Armageddon value Foo")" '^info string error: invalid value for Armageddon'
finish
