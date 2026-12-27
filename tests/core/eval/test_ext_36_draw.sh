#!/bin/bash
# EXT-36 draw scaling and mating help
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-36"
while IFS='|' read -r t fen scale total; do
    out="$(sice eval "$fen")"
    has "$t: scale $scale/64" "$out" "^Draw scale: $scale/64\$"
    [ -n "$total" ] && eq "$t: total" "$(white_eval "$out")" "$total"
done <<'T'
KNK|8/8/8/4k3/8/8/8/KN6 w - - 0 1|0|0
KRKR|8/8/8/4k3/8/r7/8/KR6 w - - 0 1|8|
opposite bishops|4k3/5pp1/4b3/8/8/4B3/4PPP1/4K3 w - - 0 1|32|
wrong bishop|7k/8/8/7P/8/8/8/3B2K1 w - - 0 1|0|0
T
h="$(term "$(sice eval "8/8/8/4k3/8/8/8/3QK3 w - - 0 1")" "Mating help")"
ok "KQK: Mating help $h > 200" test "$h" -gt 200
eq "KQK mirrored" "$(term "$(sice eval "3qk3/8/8/8/4K3/8/8/8 b - - 0 1")" "Mating help")" "-$h"

# Queen against a pawn on the 7th (ME-571): 0 = draw factor 0, 64 = no scaling. Each position also
# mirrored left to right and with swapped colours.
mirrored() {
    python3 - "$1" <<'P'
import sys
board, stm = sys.argv[1].split()[:2]
flip = "/".join(r[::-1] for r in board.split("/"))
for b in (board, flip):
    print(b, stm, "- - 0 1")
    print("/".join(reversed(b.split("/"))).swapcase(), "b" if stm == "w" else "w", "- - 0 1")
P
}
while IFS='|' read -r t fen scale; do
    got=""
    while read -r f; do
        out="$(sice eval "$f")"
        s="$(printf '%s\n' "$out" | sed -n 's/^Draw scale: \([0-9]*\)\/64$/\1/p')"
        [ -n "$(white_eval "$out")" ] || s="invalid"
        got="$got ${s:-64}"
    done < <(mirrored "$fen")
    eq "queen against pawn, $t" "$got" " $scale $scale $scale $scale"
done <<'T'
rook pawn, king b7|5q2/PK6/8/8/8/2k5/8/8 b|0
rook pawn, king b8, pawn to move|1K6/P7/8/8/8/8/6q1/7k w|0
rook pawn, stronger king close|5q2/PK6/8/3k4/8/8/8/8 b|64
rook pawn, king c7, queen away|8/P1K5/8/8/8/8/8/5q1k b|0
rook pawn, king c7, queen controls a8|8/P1K5/8/8/8/8/6q1/7k b|64
rook pawn, king c7, queen attacks the pawn|8/P1K5/8/8/8/8/5q2/7k b|64
rook pawn, king far away|8/P7/8/8/4K3/8/8/5q1k b|64
bishop pawn, king b7|8/1KP5/8/8/8/6q1/8/7k b|0
bishop pawn, king b7, distance 3|8/1KP5/8/8/2k5/8/8/6q1 b|64
bishop pawn, king b7, distance 4, rank 3|8/1KP5/8/8/8/2k5/8/6q1 b|0
bishop pawn, king d7, distance 4|8/2PK4/8/8/8/2k5/8/6q1 b|0
bishop pawn, king c8, distance 4|2K5/2P5/8/8/8/2k5/8/6q1 b|64
bishop pawn, king a8, queen away|K7/2P5/8/8/8/8/8/5q1k b|0
bishop pawn, king a8, queen controls c8|K7/2P5/8/8/6q1/8/8/7k b|64
knight pawn|8/KP6/8/8/8/8/8/5q1k b|64
central pawn|8/2KP4/8/8/8/8/8/5q1k b|64
bishop pawn on the 6th|8/1K6/2P5/8/8/8/8/5q1k b|64
rook pawn and a second pawn|8/PK6/8/8/8/8/7P/5q1k b|64
T
skip "effect on playing strength, 300 games: validation/selfplay/selfplay.py EXT-36"
finish
