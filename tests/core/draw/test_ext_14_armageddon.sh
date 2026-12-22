#!/bin/bash
# EXT-14 Armageddon
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-14"
ARM="setoption name Armageddon value"
has "option Armageddon" "$(uci)" '^option name Armageddon type combo default Off var Off var White Must Win var Black Must Win$'
s() { score "$(uci "$@")"; }
W="position fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1"; B="position fen 8/8/8/4k3/8/8/8/4K2N b - - 0 1"
eq "Off, White to move" "$(s "$ARM Off" "$W" "go depth 8")" "cp 0"
eq "White Must Win, White to move" "$(s "$ARM White Must Win" "$W" "go depth 8")" "cp -3000"
eq "Black Must Win, White to move" "$(s "$ARM Black Must Win" "$W" "go depth 8")" "cp 3000"
eq "Off, Black to move" "$(s "$ARM Off" "$B" "go depth 8")" "cp 0"
eq "White Must Win, Black to move" "$(s "$ARM White Must Win" "$B" "go depth 8")" "cp 3000"
eq "Black Must Win, Black to move" "$(s "$ARM Black Must Win" "$B" "go depth 8")" "cp -3000"

section "EXT-14 every kind of draw"
# the only move searched leads to the draw
eq "repetition (B7)" "$(s "$ARM White Must Win" "position startpos moves g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1" "go depth 4 searchmoves f6g8")" "cp 3000"
eq "50 moves (B8)" "$(s "$ARM White Must Win" "position fen 8/8/8/8/3k4/8/8/K6R w - - 99 120" "go depth 4")" "cp -3000"
eq "stalemate (B4 after f1f7)" "$(s "$ARM White Must Win" "position fen 7k/8/6K1/8/8/8/8/5Q2 w - - 0 1" "go depth 4 searchmoves f1f7")" "cp -3000"

section "EXT-14 contempt, MCTS, invalid value"
eq "Contempt has no effect" "$(s "setoption name Contempt value 100" "$ARM White Must Win" "$W" "go depth 8")" "cp -3000"
eq "opponent contempt has no effect" "$(s "setoption name UCI_RatingAdv value 300" "$ARM Black Must Win" "$W" "go depth 8")" "cp 3000"
eq "MCTS" "$(s "setoption name Use MCTS value true" "$ARM White Must Win" "$W" "go nodes 2000")" "cp -3000"
out="$(uci "$ARM Vielleicht" "$W" "go depth 8")"
has "invalid value" "$out" '^info string error: invalid value for Armageddon$'
eq "invalid value changes nothing" "$(score "$out")" "cp 0"
finish
