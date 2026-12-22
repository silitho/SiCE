#!/bin/bash
# EXT-42 further Rodent options (the old title 'without Syzygy' was wrong)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-42"
C="position fen r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"
for n in "move|e1g1" "O-O|O-O" "take|e1h1"; do
    eq "CastleNotation ${n%|*}" "$(best "$(uci "setoption name CastleNotation value ${n%|*}" "$C" "go depth 4 searchmoves e1g1")")" "${n#*|}"
done
has "O-O is accepted in position" "$(uci "$C moves O-O" d)" '^Fen: r3k2r/8/8/8/8/8/8/R4RK1 b kq '
out="$(uci "setoption name PrintPv value false" "position startpos" "go depth 6")"
hasnt "PrintPv false: no info depth lines" "$out" '^info depth'; has "bestmove comes" "$out" '^bestmove '
a="$(uci "position startpos" "go depth 6" | grep -c '^info string')"
b="$(uci "setoption name Taunting value true" "position startpos" "go depth 6" | grep -c '^info string')"
eq "Taunting: one more info string line" "$((b - a))" "1"
B=("setoption name OwnBook value true" "setoption name MainBookFile value $DATA/book_e4.bin")
has "UseBook false: search" "$(uci "${B[@]}" "setoption name UseBook value false" "position startpos" "go depth 3")" '^info depth 3 '
has "VerboseBook" "$(uci "${B[@]}" "setoption name VerboseBook value true" "position startpos" "go depth 3")" '^info string book main: e2e4 1 \(100%\)'
if [ -f "$(dirname "$ENGINE")/profiles/basic.ini" ]; then has "Personality from basic.ini" "$(printf 'uci\n' | sice)" '^option name Personality type combo .* var Alekhine '
else skip "no profiles/basic.ini next to the program"; fi
finish
