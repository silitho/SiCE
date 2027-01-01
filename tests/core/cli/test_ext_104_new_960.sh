#!/bin/bash
# EXT-104 "new 960": Chess960 games from a drawn or a given start position
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

# FEN of the given console lines followed by "fen"
fen_after() { con "$@" fen quit | grep -E '^[^ ]+/[^ ]+ [wb] ' | tail -1; }
rank1()     { printf '%s\n' "$1" | awk '{split($1,r,"/"); print r[8]}'; }

section "EXT-104  numbering (0-959, 518 is the normal position)"
for pair in 0:BBQNNRKR 518:RNBQKBNR 959:RKRNNQBB; do
    n="${pair%:*}"; want="${pair#*:}"
    out="$(con "new 960 $n" quit)"
    has "new 960 $n reports the position" "$out" "Chess960 position $n: $want"
    eq "new 960 $n white pieces" "$(rank1 "$(fen_after "new 960 $n")")" "$want"
    has "new 960 $n black pieces" "$(fen_after "new 960 $n")" "^$(printf '%s' "$want" | tr 'A-Z' 'a-z')/pppppppp/8/8/8/8/PPPPPPPP/$want w "
done

section "EXT-104  all 960 positions"
all="$( { for n in $(seq 0 959); do printf 'new 960 %s\nfen\n' "$n"; done; echo quit; } | LIMIT=300 sice 2>&1 | grep -E '^[^ ]+/[^ ]+ w [A-Ha-h]{4} - 0 1$')"
ranks="$(printf '%s\n' "$all" | awk '{split($1,r,"/"); print r[8]}')"
eq "960 positions" "$(printf '%s\n' "$ranks" | grep -c .)" "960"
eq "all different" "$(printf '%s\n' "$ranks" | sort -u | grep -c .)" "960"
bad="$(printf '%s\n' "$ranks" | awk '{
    s = $0; if (gsub(/K/, "K", s) != 1 || gsub(/Q/, "Q", s) != 1 || gsub(/R/, "R", s) != 2 ||
                gsub(/B/, "B", s) != 2 || gsub(/N/, "N", s) != 2) { print; next }
    k = index($0, "K"); r = index($0, "R"); rr = index(substr($0, r + 1), "R") + r
    b = index($0, "B"); bb = index(substr($0, b + 1), "B") + b
    if (!(r < k && k < rr) || (bb - b) % 2 == 0) print }')"
eq "king between the rooks, bishops on both colours" "$bad" ""

section "EXT-104  drawn position"
seed="setoption name RandomSeed value 7"
a="$(fen_after "$seed" "new 960")"
eq "same RandomSeed, same position" "$(fen_after "$seed" "new 960")" "$a"
drawn="$(for s in 1 2 3 4 5 6; do fen_after "setoption name RandomSeed value $s" "new 960"; done | sort -u | grep -c .)"
ok "other seeds, other positions ($drawn of 6)" test "$drawn" -ge 4
has "without RandomSeed a position is drawn" "$(con "new 960" quit)" "Chess960 position [0-9]+: [BKNQR]{8}"

section "EXT-104  the option UCI_Chess960 keeps its value"
eq "a plain new starts standard chess again" "$(fen_after "new 960 0" new)" "$STARTFEN"
has "UCI still reports the option as off" "$(con "new 960 0" uci quit)" "UCI_Chess960 type check default false"
hasnt "no book move in a 960 game" "$(con "setoption name OwnBook value true" "level depth 4" "new 960 518" e4 quit)" "book\)"

section "EXT-104  invalid input leaves the game unchanged"
start="$(fen_after "new 960 5")"
for bad in "960" "-1" "abc" "1 2" "5x"; do
    out="$(con "new 960 5" "new 960 $bad" fen quit)"
    has "new 960 $bad is refused" "$out" "Usage: new 960 \[number\]"
    eq "new 960 $bad keeps the position" "$(printf '%s\n' "$out" | grep -E '^[^ ]+/[^ ]+ [wb] ' | tail -1)" "$start"
done

section "EXT-104  savegame and loadgame"
pgn="$TMP/g.pgn"
before="$(fen_after "level depth 4" "new 960 0" e4)"
con "level depth 4" "new 960 0" e4 "savegame $pgn" quit >/dev/null
text="$(cat "$pgn" 2>/dev/null)"
has "Variant tag" "$text" '^\[Variant "Chess960"\]'
has "FEN tag with the start position" "$text" '^\[FEN "bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w '
eq "loaded game has the same position" "$(fen_after "loadgame $pgn")" "$before"
finish
