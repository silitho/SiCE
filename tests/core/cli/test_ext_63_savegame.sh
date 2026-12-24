#!/bin/bash
# EXT-63 savegame, loadgame, autosave
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
fens() { printf '%s\n' "$1" | grep -E '^[^ ]+/[^ ]+ [wb] [^ ]+ [^ ]+ [0-9]+ [0-9]+$'; }
tag() { sed -n "s/^\[$2 \"\(.*\)\"\]\$/\1/p" "$1" | tail -1; }
F="$TMP/t.pgn"

section "EXT-63 savegame and loadgame"
out="$(con "level depth 4" new e4 fen "savegame $F" new "loadgame $F" fen Nf3 undo undo undo fen)"
a="$(fens "$out" | sed -n 1p)"; b="$(fens "$out" | sed -n 2p)"
ok "position after e4 and an answer" test -n "$a" -a "$a" != "$STARTFEN"
eq "same FEN after loading" "$b" "$a"
eq "force after loading: SiCE does not answer" "$(printf '%s\n' "$out" | grep -c '^SiCE plays:')" 1
eq "undo goes back to the start" "$(fens "$out" | sed -n 3p)" "$STARTFEN"
for t in Event Site Date Round White Black Result; do has "tag $t" "$(cat "$F")" "^\[$t \".*\"\]\$"; done
hasnt "without profile and strength limit: no SiCEProfile, no SiCEElo" "$(cat "$F")" '^\[(SiCEProfile|SiCEElo) '
printf '%s\n' "level depth 2" new e4 "savegame $TMP/tal.pgn" | sice --option PersonalityFile=tal.txt --option UCI_LimitStrength=true --option UCI_Elo=1800 >/dev/null 2>&1
eq "SiCEElo with UCI_Elo 1800" "$(tag "$TMP/tal.pgn" SiCEElo)" 1800
eq "SiCEProfile with tal.txt" "$(tag "$TMP/tal.pgn" SiCEProfile)" tal.txt
cp "$PROJECT_DIR/profiles/tal.txt" "$TMP/kopie.txt"
printf '%s\n' "level depth 2" new e4 "savegame $TMP/kopie.pgn" | sice --option "PersonalityFile=$TMP/kopie.txt" >/dev/null 2>&1
eq "SiCEProfile: file name without the folder" "$(tag "$TMP/kopie.pgn" SiCEProfile)" kopie.txt
hasnt "profile without strength limit: no SiCEElo" "$(cat "$TMP/kopie.pgn")" '^\[SiCEElo '
printf '%s\n' "level depth 2" new e4 "savegame $TMP/wahl.pgn" | sice --option Personality=Tal >/dev/null 2>&1
eq "SiCEProfile with Personality Tal" "$(tag "$TMP/wahl.pgn" SiCEProfile)" tal.txt
hasnt "normal game: no FEN tag" "$(cat "$F")" '^\[(SetUp|FEN|Variant) '
has "moves in SAN" "$(cat "$F")" '^1\. e4 [a-hNBRQKO]'

section "EXT-63 several games in a file"
con force new force d4 d5 c4 "savegame $F" >/dev/null
eq "savegame appends" "$(grep -c '^\[Event ' "$F")" 2
out="$(con "loadgame $F 2" fen "loadgame $F" fen)"
eq "loadgame 2" "$(fens "$out" | sed -n 1p | cut -d' ' -f1)" "rnbqkbnr/ppp1pppp/8/3p4/2PP4/8/PP2PPPP/RNBQKBNR"
eq "loadgame without a number loads game 1" "$(fens "$out" | sed -n 2p)" "$a"
out="$(con new "loadgame $F 9" "loadgame $TMP/gibtsnicht.pgn" fen)"
eq "missing game or file: position unchanged" "$(fens "$out" | tail -1)" "$STARTFEN"

section "EXT-63 odds, FEN and Chess960 games"
O="$TMP/odds.pgn"
out="$(con "level depth 4" "new odds queen" e4 "savegame $O" fen new "loadgame $O" fen)"
eq "SetUp tag" "$(tag "$O" SetUp)" 1
eq "FEN tag" "$(tag "$O" FEN)" "rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
eq "same FEN after loading" "$(fens "$out" | sed -n 2p)" "$(fens "$out" | sed -n 1p)"
hasnt "no black queen" "$(fens "$out" | sed -n 2p | cut -d' ' -f1)" 'q'
X="$TMP/960.pgn"; S="bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9"
out="$(printf '%s\n' force "fen $S" h2h3 "savegame $X" fen new "loadgame $X" fen | sice --option UCI_Chess960=true 2>&1)"
has "Variant tag" "$(cat "$X")" '^\[Variant ".+"\]$'
eq "Chess960: same FEN after loading" "$(fens "$out" | sed -n 2p)" "$(fens "$out" | sed -n 1p)"

section "EXT-63 long game"
L="$TMP/long.pgn"; G=(); for i in $(seq 1 60); do G+=(go); done
out="$(con "level depth 3" new force "${G[@]}" "savegame $L" fen new "loadgame $L" fen)"
eq "60 half moves: same FEN after loading" "$(fens "$out" | sed -n 2p)" "$(fens "$out" | sed -n 1p)"
long="$(awk '{ if (length($0) > m) m = length($0) } END { print m }' "$L")"
ok "lines have at most 79 characters ($long)" test "$long" -le 79
ok "the moves need more than one line" test "$(grep -vc '^\[' "$L")" -gt 3

section "EXT-63 autosave"
A="$TMP/auto.pgn"
con "autosave $A" new force f3 e5 g4 Qh4 d fen new force e4 new force f3 e5 g4 Qh4 "autosave off" new force f3 e5 g4 Qh4 >/dev/null
eq "each finished game once, nothing after off" "$(grep -c '^\[Event ' "$A" 2>/dev/null)" 2
eq "Result tag" "$(tag "$A" Result)" "0-1"
has "mating move" "$(cat "$A")" 'Qh4# 0-1$'

section "EXT-63 games that end by agreement or resignation (since 0.3.72)"
W="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNB1KBNR w KQkq - 0 1"; D="$TMP/draw.pgn"; V="$TMP/draw_saved.pgn"
out="$(con "autosave $D" "level depth 4" "fen $W" go draw "savegame $V" undo "savegame $V")"
eq "draw: saved once" "$(grep -c '^\[Event ' "$D" 2>/dev/null)" 1
eq "draw: Result tag" "$(tag "$D" Result 2>/dev/null)" "1/2-1/2"
has "draw: result after the moves" "$(grep -v '^\[' "$D" 2>/dev/null)" ' 1/2-1/2$'
eq "savegame: same result, * again after undo" "$(sed -n 's/^\[Result "\(.*\)"\]$/\1/p' "$V" | tr '\n' ' ')" "1/2-1/2 * "
R="$TMP/resign.pgn"  # Black is played by the test, SiCE resigns after three bad searches of its own
out="$(printf '%s\n' "autosave $R" "level depth 4" "fen $W" go e5 d5 Nf6 Nc6 a6 h6 | sice --option "Can resign=true" --option "Resign threshold=100" 2>&1)"
has "SiCE resigns a queen down" "$out" 'SiCE resigns'
eq "resignation: saved once" "$(grep -c '^\[Event ' "$R" 2>/dev/null)" 1
eq "resignation: Result tag" "$(tag "$R" Result 2>/dev/null)" "0-1"
has "resignation: result after the moves" "$(grep -v '^\[' "$R" 2>/dev/null)" ' 0-1$'
finish
