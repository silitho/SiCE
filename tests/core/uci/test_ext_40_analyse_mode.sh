#!/bin/bash
# EXT-40 UCI_AnalyseMode
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

B9="position fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1"
section "EXT-40"
# depth 4: from depth 5 on DynamicContempt (EXT-60) changes the value
eq "Contempt 50 without analyse mode" "$(score "$(uci "setoption name Contempt value 50" "$B9" "go depth 4")")" "cp -50"
eq "Contempt 50 with analyse mode" "$(score "$(uci "setoption name Contempt value 50" "setoption name UCI_AnalyseMode value true" "$B9" "go depth 4")")" "cp 0"
book=("setoption name OwnBook value true" "setoption name MainBookFile value $DATA/book_e4.bin")
hasnt "book move without analyse mode" "$(uci "${book[@]}" "position startpos" "go movetime 200")" '^info depth'
has "no book move in analyse mode" "$(uci "${book[@]}" "setoption name UCI_AnalyseMode value true" "position startpos" "go movetime 200")" '^info depth'
finish
