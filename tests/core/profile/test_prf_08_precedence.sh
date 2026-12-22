#!/bin/bash
# PRF-08 later values win
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-08"
B9="position fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1"
A="$PF $PROJECT_DIR/profiles/ampere.txt"
eq "ampere.txt, then Contempt 30" "$(score "$(uci "$A" "setoption name Contempt value 30" "$B9" "go depth 4")")" "cp -30"
a="$(values "$(uci "$A" eval)")"
eq "loading again resets setoption" "$(values "$(uci "$A" "setoption name PawnValueMg value 200" "$A" eval)")" "$a"
eq "setoption after the profile" "$(values "$(uci "$A" "setoption name PawnValueMg value 200" eval)" | sed 's#/.*##')" "P 200"
finish
