#!/bin/bash
# STR-01 to STR-06; STR-07 is test_str07_elo_calibration.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "STR-01"
eq "bench after PersonalityFile <empty>" "$(nodes "$(uci "$PF $PROJECT_DIR/profiles/tal.txt" "$PF <empty>" bench)")" "$(nodes "$(sice bench)")"
section "STR-02"
L="setoption name UCI_LimitStrength value true"
for t in "1500 200" "2000 5500"; do
    n="$(info_val "$(uci "setoption name RandomSeed value 1" "$L" "setoption name UCI_Elo value ${t% *}" "position startpos" "go movetime 3000")" nps)"
    ok "Elo ${t% *}: nps $n < ${t#* }" test -n "$n" -a "${n:-99999}" -lt "${t#* }"
done
section "STR-03  table in help.md"
while read -r elo nps blur; do
    has "$elo: $nps / $blur" "$(LC_ALL=C sed $'s/\xe2\x80\xaf//g; s/ //g' "$PROJECT_DIR/help.md" | grep '^|')" "^\\|$elo\\|$nps\\|$blur\\|"
done <<'T'
800 14 233
1500 171 0
2000 4714 0
2800 1206753 0
T
section "STR-04, STR-05"
# RandomSeed is set again before each Elo value, so the random part is the same everywhere
lines=("$L"); for e in $(seq 800 100 2800); do lines+=("setoption name RandomSeed value 1" "setoption name UCI_Elo value $e"); done
out="$(uci "${lines[@]}" | grep '^info string strength: ' | tail -21)"
eq "format of all messages" "$(printf '%s\n' "$out" | grep -cE '^info string strength: elo [0-9]+ nps [0-9]+ blur [0-9]+ bookdepth ')" "21"
eq "nps never falls, blur never rises" "$(printf '%s\n' "$out" | awk '{if (NR>1 && ($6<n || $8>b)) bad++; n=$6; b=$8} END{print bad+0}')" "0"
has "UCI_LimitStrength also prints the message" "$(uci "$L")" '^info string strength: elo '
section "STR-06"
n="$(info_val "$(uci "setoption name NpsLimit value 5000" "position startpos" "go movetime 3000")" nps)"
ok "NpsLimit 5000: nps $n <= 5500" test -n "$n" -a "${n:-99999}" -le 5500
ev() { white_eval "$(uci "setoption name RandomSeed value $1" "setoption name EvalBlur value 200" "position startpos" eval)"; }
eq "EvalBlur 200, same seed" "$(ev 1)" "$(ev 1)"
ok "EvalBlur 200, other seed" test "$(ev 1)" != "$(ev 2)"
finish
