#!/bin/bash
# CLI-01 to CLI-13, MOD-03 console mode
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

row() { printf '%s\n' "$1" | grep -E "^$2 " | tail -1; }
fen() { printf '%s\n' "$1" | sed -n 's/^Fen: //p' | tail -1; }
section "CLI-01, CLI-12"
out="$(con new)"
eq "first board line" "$(printf '%s\n' "$out" | grep -E '^[1-8] ' | head -1)" "8 r n b q k b n r"
eq "last board line" "$(printf '%s\n' "$out" | grep -E '^[1-8] ' | tail -1)" "1 R N B Q K B N R"
has "files" "$out" '^  a b c d e f g h$'
has "unicode on" "$(con new "unicode on" d)" '♜ ♞ ♝ ♛ ♚ ♝ ♞ ♜'
eq "unicode off" "$(row "$(con new "unicode on" "unicode off" d)" 8)" "8 r n b q k b n r"
section "CLI-02"
out="$(con new "level depth 3" e4)"
eq "white pawn on e4" "$(row "$out" 4 | cut -c1-11)" "4 . . . . P"
has "SiCE answers" "$out" '^SiCE plays: '
has "White to move again" "$(fen "$out")" ' w '
eq "UCI notation gives the same position" "$(fen "$(con new force g1f3)")" "$(fen "$(con new force Nf3)")"
for t in "exd5|4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1|4k3/8/8/3P4/8/8/8/4K3 b" "O-O|4k3/8/8/8/8/8/8/4K2R w K - 0 1|4k3/8/8/8/8/8/8/5RK1 b" "e8=Q|8/4P1k1/8/8/8/8/8/4K3 w - - 0 1|4Q3/6k1/8/8/8/8/8/4K3 b"; do
    IFS='|' read -r m f want <<< "$t"
    has "SAN $m" "$(fen "$(con force "fen $f" "$m")")" "^$want "
done
out="$(con new force e5 fen)"
has "illegal move" "$out" '^Illegal move: e5$'
eq "position stays" "$(printf '%s\n' "$out" | tail -1)" "$STARTFEN"
section "CLI-03, CLI-04"
eq "e4, answer, undo, undo" "$(con new "level depth 3" e4 undo undo fen | tail -1)" "$STARTFEN"
eq "fen after new" "$(con new fen | tail -1)" "$STARTFEN"
eq "fen sets the position" "$(con "fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1" fen | tail -1)" "8/8/8/4k3/8/8/8/4K2N w - - 0 1"
section "CLI-05, CLI-06"
out="$(con new "level depth 1" go)"
has "go plays a move" "$out" '^SiCE plays: '
has "Black to move afterwards" "$(fen "$out")" ' b '
py <<'P'
from uciclient import *
e = Engine(std=False)
e.send("new"); e.send("level depth 1"); t0 = e.send("go"); t, l, _ = e.wait("^SiCE plays", 5)
check("level depth 1: answer in less than 1 s", l and t - t0 < 1, f"{(t-t0)*1000:.0f} ms" if l else "none")
e.send("new"); e.send("level 1"); t0 = e.send("go"); t, l, _ = e.wait("^SiCE plays", 10)
check("level 1: about 1 s per move", l and 0.2 <= t - t0 <= 1.3, f"{(t-t0)*1000:.0f} ms" if l else "none")
e.quit()
P
section "CLI-07"
for c in d print; do
    out="$(con new $c)"
    has "$c: Fen" "$out" "^Fen: rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1\$"
    has "$c: Key" "$out" '^Key: 463b96181691fc9c$'
    has "$c: side to move" "$out" '^Side to move: white$'
done
section "CLI-08, CLI-09, CLI-10"
eq "flip: rank 1 on top" "$(con flip | grep -E '^[1-8] ' | head -1 | cut -c1)" "1"
eq "flip twice" "$(con flip flip | grep -E '^[1-8] ' | tail -8 | head -1)" "8 r n b q k b n r"
echo 'setoption name PawnValueMg value 120' > "$TMP/p.txt"
eq "profile" "$(values "$(con "profile $TMP/p.txt" eval)" | cut -c1-6)" "P 120/"
has "profile, missing file" "$(con "profile /gibtsnicht.txt")" 'personality file not found: /gibtsnicht.txt'
out="$(con new force e4 e5)"
has "force, e4, e5: White to move" "$(fen "$out")" '^rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w '
hasnt "SiCE does not move" "$out" 'SiCE plays'
section "CLI-11"
out="$(con help)"
for c in new '<move>' undo fen go 'level <seconds>' 'level depth' 'd \| print' flip profile force help unicode perft bench eval; do has "help names $c" "$out" "(^|[ |])$c"; done
section "CLI-13"
out="$(con force "fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1" a1a8)"; has "mate by White" "$out" '^Result: 1-0 .+'
out="$(con new force f3 e5 g4 Qh4)"; has "mate by Black" "$out" '^Result: 0-1 .+'
out="$(con force "fen 7k/8/6K1/8/8/8/5Q2/8 w - - 0 1" Qf7)"; has "stalemate" "$out" '^Result: 1/2-1/2 .+'
out="$(con new force Nf3 Nf6 Ng1 Ng8 Nf3 Nf6 Ng1 Ng8)"; has "threefold repetition" "$out" '^Result: 1/2-1/2 .+'
section "MOD-04, MOD-06"
eq "uci from console mode" "$(con new uci | tail -1)" "uciok"
con new quit > /dev/null; eq "quit: exit code" "$?" "0"
finish
