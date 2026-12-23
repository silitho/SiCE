#!/bin/bash
# EXT-72 console command threat: what the opponent would play if it were their turn (FR-171)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

MOVE='[A-Za-z][A-Za-z0-9=+#-]*'
threat() { con "$@" | grep -E '^(Threat|No threat|Result)'; }
AFTER_BC4="r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq"
QUIET="fen r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQK2R b KQkq - 0 1"

section "EXT-72  examples of the SPEC"
eq "mate threat" "$(threat new force e4 e5 Qh5 Nc6 Bc4 threat)" "Threat: Qxf7# (h5f7), score #1, line Qxf7#"
eq "side to move in check" "$(threat "fen 4k3/8/8/8/8/8/4r3/4K3 w - - 0 1" threat)" "No threat search: the side to move is in check"
eq "stalemate" "$(threat "fen 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1" threat)" "Result: 1/2-1/2 (stalemate)"
eq "opponent without a legal move" "$(threat "fen k7/2Q5/2K5/8/8/8/8/8 w - - 0 1" threat)" "No threat: the opponent would have no legal move"
has "level depth 8: format and depth" "$(threat "level depth 8" new threat)" "^Threat: $MOVE \([a-h][78][a-h][56]\), score [+-][0-9]+\.[0-9]{2}, depth 8, line $MOVE"

section "EXT-72  line, legal moves"
# The line is played from the position after the null move: every move must be accepted.
i=0
while IFS='|' read -r fen null; do
    i=$((i + 1))
    out="$(threat "level depth 8" "fen $fen" threat)"
    line="${out##*, line }"; n="$(echo "$line" | wc -w | tr -d ' ')"
    first="$(echo "$out" | sed -E 's/^Threat: ([^ ]+) .*/\1/')"
    ok "position $i: 1 to 8 half-moves (${n})" test "$n" -ge 1 -a "$n" -le 8
    eq "position $i: line begins with the threat" "${line%% *}" "$first"
    # shellcheck disable=SC2086
    after="$(con force "fen $null" fen $line fen)"
    hasnt "position $i: all moves of the line are legal" "$after" '[Ii]llegal|[Uu]nknown|[Ee]rror'
    moves="$(printf '%s\n' "$after" | grep -E ' [wb] [KQkq-]+ [a-h1-8-]+ [0-9]+ [0-9]+$' | grep -v '^Fen:' | tail -1)"
    ok "position $i: the line changes the position" test -n "$moves" -a "$moves" != "$null"
done <<'P'
r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQK2R b KQkq - 0 1|r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQK2R w KQkq - 0 1
rnbqkbnr/ppp2ppp/8/3pp3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq d6 0 3|rnbqkbnr/ppp2ppp/8/3pp3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 0 3
4k3/8/8/8/3pP3/8/8/4K3 b - e3 0 1|4k3/8/8/8/3pP3/8/8/4K3 w - - 0 1
P
# The score is the opponent's: White is a queen up, so White's threat is good for White.
has "score from the opponent's view: +" "$(threat "level depth 6" "fen 4k3/pppp4/8/8/8/8/PPPP4/3QK3 b - - 0 1" threat)" 'score (\+[1-9]|#[0-9])'
has "score from the opponent's view: -" "$(threat "level depth 6" "fen 4k3/pppp4/8/8/8/8/PPPP4/3QK3 w - - 0 1" threat)" 'score -([1-9]|#[0-9])'

section "EXT-72  the game stays as it is"
out="$(con new force e4 e5 Qh5 Nc6 Bc4 fen "savegame $TMP/a.pgn" threat fen "savegame $TMP/b.pgn" undo fen)"
fens="$(printf '%s\n' "$out" | grep -E '^[^ :]+/[^ ]+ [wb] ')"
eq "fen before threat" "$(echo "$fens" | sed -n 1p)" "$AFTER_BC4 - 3 3"
eq "fen after threat" "$(echo "$fens" | sed -n 2p)" "$AFTER_BC4 - 3 3"
eq "undo takes back the last move of the game" "$(echo "$fens" | sed -n 3p)" "r1bqkbnr/pppp1ppp/2n5/4p2Q/4P3/8/PPPP1PPP/RNB1KBNR w KQkq - 2 3"
ok "savegame before threat" test -s "$TMP/a.pgn"
eq "saved game after threat" "$(cat "$TMP/b.pgn" 2>&1)" "$(cat "$TMP/a.pgn" 2>&1)"
black() { printf '%s\n' "$1" | grep -E '^[^ :]+/[^ ]+ [wb] ' | tail -1 | awk '{print $2, $NF}'; }
eq "force stays on: no reply to e4" "$(black "$(con "level depth 2" new force threat e4 fen)")" "b 1"
eq "without force SiCE still replies to e4" "$(black "$(con "level depth 2" new threat e4 fen)")" "w 2"

section "EXT-72  full strength"
# At UCI_Elo 1320 depth 8 takes minutes, so the same result within the time limit also shows the full speed.
full="$(threat "level depth 8" "$QUIET" threat)"; has "reference" "$full" 'depth 8'
limited() { printf '%s\n' "level depth 8" "$QUIET" threat | LIMIT=20 sice "$@" 2>&1 | grep '^Threat'; }
for seed in 1 2 3; do
    eq "UCI_Elo 1320, seed $seed: same result" \
        "$(limited --option UCI_LimitStrength=true --option UCI_Elo=1320 --option RandomSeed=$seed)" "$full"
done
printf 'setoption name MoveError value 1000\nsetoption name BlunderError value 2000\nsetoption name BlunderPercent value 100\n' > "$TMP/errors.txt"
eq "profile with errors: same result" "$(limited --option "PersonalityFile=$TMP/errors.txt")" "$full"
eq "HumanErrors at UCI_Elo 1320: same result" "$(limited --option UCI_LimitStrength=true --option UCI_Elo=1320 --option HumanErrors=true)" "$full"
# the same profile does change the moves that SiCE plays
moves() { local s; for s in 1 2 3 4 5 6; do printf '%s\n' "level depth 6" "$QUIET" go | LIMIT=20 sice --option RandomSeed=$s "$@" 2>&1 | grep -iE '^(my move|sice|move)'; done | sort -u | wc -l; }
ok "the profile with errors changes the played moves" test "$(moves --option "PersonalityFile=$TMP/errors.txt")" -gt 1

section "EXT-72  during analyze"
py <<'P'
from uciclient import *
e = Engine(std=False)
e.send("new"); e.send("force"); e.send("level depth 6"); e.send("e4"); e.send("analyze")
_, l, _ = e.wait(r"^ *6 +[+-]", 20); check("analysis runs", l)
e.send("threat")
_, stop, _ = e.wait("^Analysis stopped", 5); check("threat ends the analysis", stop)
_, l, _ = e.wait("^Threat: ", 20); check("then threat is carried out", l and "depth 6" in l, l)
e.send("fen"); _, l, _ = e.wait("^rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b ", 5); check("position unchanged", l)
e.quit()
P
finish
