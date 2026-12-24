#!/bin/bash
# PRF-05 strength and style options of a profile
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-05"
echo 'setoption name NpsLimit value 10000' > "$TMP/n.txt"
n="$(info_val "$(uci "$PF $TMP/n.txt" "position startpos" "go movetime 3000")" nps)"
ok "NpsLimit 10000: nps $n <= 11000" test "${n:-0}" -gt 0 -a "${n:-99999}" -le 11000
echo 'setoption name Contempt value 50' > "$TMP/c.txt"
eq "Contempt 50 in B9 (depth 4, before EXT-60)" "$(score "$(uci "$PF $TMP/c.txt" "position fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1" "go depth 4")")" "cp -50"
printf 'setoption name UCI_LimitStrength value true\nsetoption name UCI_Elo value 1500\n' > "$TMP/e.txt"
n="$(info_val "$(uci "$PF $TMP/e.txt" "position startpos" "go movetime 3000")" nps)"
ok "UCI_Elo 1500: nps $n < 400" test "${n:-9999}" -lt 400
a="$(info_val "$(uci "position startpos" "go depth 9")" nodes)"
for o in "SearchSkill 3" "Selectivity 50"; do
    echo "setoption name ${o% *} value ${o#* }" > "$TMP/s.txt"
    b="$(info_val "$(uci "$PF $TMP/s.txt" "position startpos" "go depth 9")" nodes)"
    ok "$o changes the search ($a, $b nodes)" test "${b:-$a}" -ne "$a"
done
printf 'setoption name EvalBlur value 200\n' > "$TMP/b.txt"
ok "EvalBlur changes eval" test "$(white_eval "$(uci "$PF $TMP/b.txt" "position startpos" eval)")" != "$(white_eval "$(uci "position startpos" eval)")"
printf 'setoption name MainBookFile value %s\n' "$DATA/book_e4.bin" > "$TMP/m.txt"
out="$(uci "setoption name OwnBook value true" "$PF $TMP/m.txt" "position startpos" "go depth 5")"
hasnt "MainBookFile is used" "$out" '^info depth'
finish
