#!/bin/bash
# ERR-02 illegal move
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ERR-02"
out="$(uci "position startpos moves e2e4 e7e5 e4e5 g1f3" d isready)"
has "message with the move" "$out" '^info string error: illegal move e4e5'
has "moves before it are played, the rest is dropped" "$out" '^Fen: rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w'
eq "still answers isready" "$(printf '%s\n' "$out" | tail -1)" "readyok"
for m in e2e5 xyz e7e8k 0000; do has "$m" "$(uci "position startpos moves $m")" "^info string error: illegal move $m"; done
finish
