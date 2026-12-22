#!/bin/bash
# EXT-13 contempt depending on the opponent
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-13"
B9="position fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1"
OPP="setoption name UCI_Opponent value"
ADV="setoption name UCI_RatingAdv value"
out="$(uci)"
has "option UCI_Opponent" "$out" '^option name UCI_Opponent type string'
has "option UCI_RatingAdv" "$out" '^option name UCI_RatingAdv type spin default 0 min -10000 max 10000$'

# t <text> <score> <message or -> <options...>
t() {
    local text="$1" want="$2" msg="$3" out; shift 3
    out="$(uci "$@" "$B9" "go depth 4")"
    eq "$text: score" "$(score "$out")" "$want"
    if [ "$msg" = - ]; then hasnt "$text: no message" "$out" '^info string opponent:'
    else has "$text: message" "$out" "^info string opponent: $msg\$"; fi
}
t "no options" "cp 0" -
t "GM 2500 computer" "cp -30" 'rating advantage 300 contempt \+30' "$OPP GM 2500 computer X"
t "UCI_RatingAdv -300" "cp 30" 'rating advantage -300 contempt -30' "$ADV -300"
t "no Elo" "cp 0" - "$OPP none none human X"
t "limited to +50" "cp -50" 'rating advantage 2000 contempt \+50' "$ADV 2000"
t "limited to -50" "cp 50" 'rating advantage -2000 contempt -50' "$ADV -2000"
t "UCI_RatingAdv goes before UCI_Opponent" "cp -10" 'rating advantage 100 contempt \+10' "$ADV 100" "$OPP GM 2500 computer X"
t "added to Contempt" "cp -50" 'rating advantage 300 contempt \+30' "setoption name Contempt value 20" "$OPP GM 2500 computer X"
t "total at most 500" "cp -500" 'rating advantage 300 contempt \+30' "setoption name Contempt value 490" "$OPP GM 2500 computer X"
t "own Elo is UCI_Elo with UCI_LimitStrength" "cp 30" 'rating advantage -300 contempt -30' \
    "setoption name UCI_Elo value 2000" "setoption name UCI_LimitStrength value true" "$OPP none 2300 human X"
finish
