#!/bin/bash
# EXT-36 draw scaling and mating help
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-36"
while IFS='|' read -r t fen scale total; do
    out="$(sice eval "$fen")"
    has "$t: scale $scale/64" "$out" "^Draw scale: $scale/64\$"
    [ -n "$total" ] && eq "$t: total" "$(white_eval "$out")" "$total"
done <<'T'
KNK|8/8/8/4k3/8/8/8/KN6 w - - 0 1|0|0
KRKR|8/8/8/4k3/8/r7/8/KR6 w - - 0 1|8|
opposite bishops|4k3/5pp1/4b3/8/8/4B3/4PPP1/4K3 w - - 0 1|32|
wrong bishop|7k/8/8/7P/8/8/8/3B2K1 w - - 0 1|0|0
T
h="$(term "$(sice eval "8/8/8/4k3/8/8/8/3QK3 w - - 0 1")" "Mating help")"
ok "KQK: Mating help $h > 200" test "$h" -gt 200
eq "KQK mirrored" "$(term "$(sice eval "3qk3/8/8/8/4K3/8/8/8 b - - 0 1")" "Mating help")" "-$h"
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-36"
finish
