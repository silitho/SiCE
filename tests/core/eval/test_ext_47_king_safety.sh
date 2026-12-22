#!/bin/bash
# EXT-47 safe checks in king safety
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-47"
has "compile switch is on" "$(cat "$PROJECT_DIR/src/evaluate.cpp")" 'constexpr bool SafeChecks = true;'
# The white queen has safe checks on the open black king; without the queen there are none.
F="r4rk1/pp6/8/8/8/3Q4/PP3PPP/R4RK1 w - - 0 1"
a="$(term "$(sice eval "$F")" "King safety" mg)"
b="$(term "$(sice --option "OwnAttack=0" --option "OppAttack=0" eval "$F")" "King safety" mg)"
ok "the attack is part of King safety ($a with, $b without attack weight)" test "$a" -gt "$b"
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-47"
finish
