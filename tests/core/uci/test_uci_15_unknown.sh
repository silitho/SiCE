#!/bin/bash
# UCI-15 unknown commands, ERR-06 blank lines and spaces
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "UCI-15"
out="$(uci foo isready)"
has "message with the line" "$out" '^info string unknown command: foo$'
eq "still answers isready" "$(printf '%s\n' "$out" | tail -1)" "readyok"
out="$(uci "foo bar 123" isready)"
has "whole line is quoted" "$out" '^info string unknown command: foo bar 123$'
section "ERR-06"
out="$(uci "" "   " "  position   startpos   moves  e2e4 " "  d  ")"
hasnt "blank lines are no commands" "$out" 'unknown command|error'
has "extra spaces are ignored" "$out" '^Fen: rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b '
finish
