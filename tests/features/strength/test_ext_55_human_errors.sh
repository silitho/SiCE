#!/bin/bash
# EXT-55 human errors
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-55"
L=("setoption name UCI_LimitStrength value true" "setoption name UCI_Elo value 1200")
R='^info string strength: elo [0-9]+ .*knowledge [0-9]+ moveerror [0-9]+ blundererror [0-9]+ blunderpercent [0-9]+'
out="$(uci "${L[@]}" "setoption name HumanErrors value true")"
has "strength message" "$out" "$R"
k="$(printf '%s\n' "$out" | sed -nE 's/.* knowledge ([0-9]+) .*/\1/p' | tail -1)"
ok "knowledge $k between 56 and 60" test "${k:-0}" -ge 56 -a "${k:-0}" -le 60
has "MoveError 50" "$(uci "${L[@]}" "setoption name HumanErrors value true" "setoption name MoveError value 50")" 'moveerror 50( |$)'
hasnt "without the options: no such fields" "$(uci "${L[@]}")" 'knowledge|moveerror'
G=("position startpos" "go depth 8")
eq "HumanErrors false, all 0: same bestmove" "$(best "$(uci "setoption name HumanErrors value false" "setoption name MoveError value 0" "setoption name BlunderError value 0" "setoption name BlunderPercent value 0" "${G[@]}")")" "$(best "$(uci "${G[@]}")")"
eq "bench keeps full knowledge" "$(nodes "$(sice --option MoveError=50 bench)")" "$BENCH_NODES"
finish
