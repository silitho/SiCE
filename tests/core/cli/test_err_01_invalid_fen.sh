#!/bin/bash
# ERR-01 invalid FEN
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ERR-01  message, the previous position stays"
while IFS='|' read -r t fen; do
    out="$(uci "position startpos moves e2e4" "position fen $fen" d isready)"
    if printf '%s\n' "$out" | grep -q '^info string error: invalid FEN' && printf '%s\n' "$out" | grep -q '^Fen: rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b' \
        && [ "$(printf '%s\n' "$out" | tail -1)" = readyok ]; then pass "$t"; else fail "$t: $fen" "$out"; fi
done <<'T'
no FEN|kein fen
rank with 9 files|rnbqkbnr/pppppppp/9/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1
seven ranks|rnbqkbnr/pppppppp/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1
no king|8/8/8/8/8/8/8/K7 w - - 0 1
wrong side to move|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR x KQkq - 0 1
half-move counter 151|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 151 200
half-move counter with 4 digits|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0001 1
move number with 5 digits|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 10000
wrong castling character|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQxq - 0 1
castling character twice|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KKkq - 0 1
castling right without rook|4k3/8/8/8/8/8/8/4K3 w K - 0 1
en passant square on the wrong rank|rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e6 0 1
en passant square on rank 3 with White to move|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq e3 0 1
longer than 128 characters|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
T

section "ERR-01  the limits themselves are still valid"
START="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq -"
while IFS='|' read -r t fen; do
    out="$(uci "position startpos moves e2e4" "position fen $fen" d)"
    hasnt "$t: accepted" "$out" 'invalid FEN'
    has "$t: position set" "$out" '^Fen: rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w '
done <<T
half-move counter 150|$START 150 200
half-move counter with 3 digits|$START 007 20
move number with 4 digits|$START 0 9999
T

section "ERR-01  Chess960 castling files"
C960="bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w"
try() { uci "setoption name UCI_Chess960 value true" "position startpos moves e2e4" "position fen $1" d; }
hasnt "HFhf fits the rooks" "$(try "$C960 HFhf - 0 1")" 'invalid FEN'
for r in AFhf HHhf HFhfx; do
    out="$(try "$C960 $r - 0 1")"
    has "$r: message" "$out" '^info string error: invalid FEN'
    has "$r: the previous position stays" "$out" '^Fen: rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b '
done
finish
