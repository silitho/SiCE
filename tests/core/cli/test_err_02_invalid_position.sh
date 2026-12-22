#!/bin/bash
# ERR-02 illegal move after a FEN
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ERR-02  position fen ... moves"
out="$(uci "position fen 8/P6k/8/8/8/8/8/K7 w - - 0 1 moves a7a8" d)"
has "promotion without piece" "$out" '^info string error: illegal move a7a8'
has "the position of the FEN stays" "$out" '^Fen: 8/P6k/8/8/8/8/8/K7 w'
out="$(uci "position fen 4k3/8/8/8/8/8/4r3/4K3 w - - 0 1 moves e1d2" d)"
has "a legal move is played" "$(uci "position fen 4k3/8/8/8/8/8/8/4K3 w - - 0 1 moves e1d1" d)" '^Fen: 4k3/8/8/8/8/8/8/3K4 b'
has "king into check (Kd2)" "$out" '^info string error: illegal move e1d2'
finish
