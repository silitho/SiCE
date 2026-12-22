#!/bin/bash
# EXT-49 MultiPV_cp, FiftyMoveDistance, White Contempt
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-49  MultiPV_cp"
out="$(uci "setoption name MultiPV value 6" "setoption name MultiPV_cp value 8" "position startpos" "go depth 10")"
bad="$(printf '%s\n' "$out" | awk '/^info depth .* pv /{for(i=1;i<NF;i++){if($i=="multipv")m=$(i+1);if($i=="cp")c=$(i+1)} if(m==1)b=c; else if(b-c>8)n++} END{print n+0}')"
eq "lines more than 8 cp behind the best" "$bad" "0"
ok "at least one line shown" test "$(printf '%s\n' "$out" | grep -c 'multipv 1 ')" -gt 0
all="$(uci "setoption name MultiPV value 6" "position startpos" "go depth 10" | grep -c ' pv ')"
ok "fewer lines than without the option" test "$(printf '%s\n' "$out" | grep -c ' pv ')" -lt "$all"
section "EXT-49  FiftyMoveDistance"
P="position fen 8/5k2/8/8/3R4/8/2K5/8 w - - 18 60"
eq "distance 10" "$(score "$(uci "setoption name FiftyMoveDistance value 10" "$P" "go depth 12")")" "cp 0"
s="$(score "$(uci "setoption name FiftyMoveDistance value 50" "$P" "go depth 12")")"
case "$s" in "cp "-*|"cp 0"|"") fail "distance 50 shows an advantage for White, got '$s'" ;; "mate "[1-9]*) pass "distance 50 ($s)" ;; *) ok "distance 50 shows a clear advantage ($s)" test "${s#cp }" -ge 200 ;; esac
section "EXT-49  White Contempt"
# depth 4: from depth 5 on DynamicContempt (EXT-60) changes the value
P="position fen 8/8/8/4k3/8/8/4K3/8 b - - 0 1"
eq "off" "$(score "$(uci "setoption name Contempt value 50" "$P" "go depth 4")")" "cp -50"
eq "on" "$(score "$(uci "setoption name Contempt value 50" "setoption name White Contempt value true" "$P" "go depth 4")")" "cp 50"
finish
