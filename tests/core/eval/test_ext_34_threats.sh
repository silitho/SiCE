#!/bin/bash
# EXT-34 threats and space
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-34"
F="4k3/8/8/4n3/3Q4/8/8/4K3 w - - 0 1"
out="$(sice eval "$F")"
eq "Threats Mg Eg" "$(term "$out" Threats mg) $(term "$out" Threats eg)" "9 45"
old="$(sice --option "PersonalityFile=$DATA/params_0_3_67.txt" eval "$F")"
eq "without the terms of EXT-96: hanging knight 16/25 minus unguarded queen 5/9" "$(term "$old" Threats mg) $(term "$old" Threats eg)" "11 16"
out="$(sice eval "4k3/8/8/3q4/4N3/8/8/4K3 b - - 0 1")"
eq "mirror image" "$(term "$out" Threats mg) $(term "$out" Threats eg)" "-9 -45"
O="r1bqkbnr/pppp1ppp/2n5/4p3/3PP3/5N2/PPP2PPP/RNBQKB1R b KQkq - 0 3"
eq "Space 0 keeps the term 0" "$(term "$(sice eval "$O")" Space mg)" "0"
ok "Space 150 changes the term" test "$(term "$(sice --option "Space=150" eval "$O")" Space mg)" -ne 0
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-34"
finish
