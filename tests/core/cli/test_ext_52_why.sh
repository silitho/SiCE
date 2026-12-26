#!/bin/bash
# EXT-52 why (fingerprint: features/fingerprint)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-52 why"
G=("level depth 10" new force e4 e5)
TERM="[A-Z][A-Za-z -]*[a-z] [+-][0-9]+\.[0-9][0-9]"
out="$(con "${G[@]}" Qh5 why)"
has "why after Qh5" "$out" "^Best: [A-Za-z0-9+#=-]+ [+-][0-9]+\.[0-9]{2}, Qh5: [+-][0-9]+\.[0-9]{2} \(side to move's view\)\$"
line="$(printf '%s\n' "$out" | sed -n 's/^Difference at the end of both lines: //p')"
has "one to six terms" "$line" "^$TERM(, $TERM){0,5}\$"
n="$(printf '%s\n' "$line" | tr ',' '\n' | grep -oE '[0-9]+\.[0-9]{2}')"
eq "terms sorted by size" "$(echo $n)" "$(echo $(printf '%s\n' "$n" | sort -rn))"
ev="$(con new eval)"
miss=""; while IFS= read -r t; do t="$(printf '%s' "$t" | sed -E 's/^ *//; s/ [+-][0-9.]+$//')"; printf '%s\n' "$ev" | grep -Fq "$t" || miss="$miss [$t]"; done <<< "$(printf '%s\n' "$line" | tr ',' '\n')"
eq "names of the terms as in eval, missing" "$miss" ""
b="$(printf '%s\n' "$out" | sed -nE 's/^Best: [A-Za-z0-9+#=-]+ ([+-][0-9.]+), Qh5: ([+-][0-9.]+) .*/\1 \2/p')"
ok "best move has the higher value ($b)" awk "BEGIN{split(\"$b\",v,\" \"); exit !(v[1]+0 > v[2]+0)}"

has "why with a move in the current position" "$(con "${G[@]}" "why Qh5")" '^Best: [A-Za-z0-9+#=-]+ [+-][0-9.]+, Qh5: '
out="$(con "${G[@]}" "why Qh5" fen)"
eq "why changes nothing" "$(printf '%s\n' "$out" | tail -1)" "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2"
has "best move" "$(con "level depth 6" "fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" "why Ra8")" '^Ra8#? is the best move SiCE finds\.$'
has "best move, already played" "$(con "level depth 6" force "fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" Ra8 why)" '^Ra8#? is the best move SiCE finds\.$'
# Two mates in one: neither move is better, so no comparison (ME-387)
two=""; for m in Ra8 Rb8; do two="$two$(con "level depth 6" "fen 6k1/5ppp/8/8/8/8/5PPP/RR4K1 w - - 0 1" "why $m")
"; done
has "equally good move" "$two" '^SiCE finds nothing better than R[ab]8#?\.$'
hasnt "equally good move: no comparison" "$two" '^(Best|Difference)'
# Every legal move of three positions: the best move is always rated higher than the given one
bad=""; n=0
for f in "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2" "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3" "8/5k2/8/3p4/3P4/8/5K2/8 w - - 0 1"; do
    cmds=(); for m in $(sice divide 1 "$f" | sed -nE 's/^([a-h][1-8][a-h][1-8]): .*/\1/p'); do cmds+=("why $m"); done
    out="$(con "level depth 6" "fen $f" "${cmds[@]}")"
    n=$((n + $(printf '%s\n' "$out" | grep -cE '^Best: |^SiCE finds nothing better than | is the best move SiCE finds')))
    bad="$bad$(printf '%s\n' "$out" | sed -nE 's/^Best: [^ ]+ ([+-][0-9.]+), [^ ]+: ([+-][0-9.]+) .*/\1 \2/p' | awk '$1 + 0 <= $2 + 0')"
done
ok "every legal move answered ($n)" test "$n" -ge 60
eq "given move rated at least as high as the best one" "$bad" ""
# ME-428: a mate is named as the reason; otherwise the terms favour the better move
KE8="3q4/3bkrQB/p1r1pP2/1p1p4/5P2/P1P1B3/1P4P1/R3K2R b KQ - 0 25"
out="$(con "level depth 10" "fen $KE8" "why Ke8")"
has "the given move is mated" "$out" '^After Ke8 comes mate in 2: Q[A-Za-z0-9+]+ Rf8 Bg6#$'
hasnt "no evaluation terms next to a mate" "$out" '^Difference'
has "the best move mates" "$(con "level depth 6" "fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" "why h3")" '^Ra8# mates at once\.$'
bad=""; n=0
while IFS='|' read -r f m; do
    line="$(con "level depth 10" "fen $f" "why $m" | sed -n 's/^Difference at the end of both lines: //p')"; [ -n "$line" ] || continue
    n=$((n + 1)); s="$(printf '%s\n' "$line" | grep -oE '[+-][0-9]+\.[0-9]{2}' | awk '{s += $1} END {print (s > 0)}')"; [ "$s" = 1 ] || bad="$bad [$f $m: $line]"
done <<'F'
r1bqkb1r/pp1ppp1p/2n3p1/3nP3/8/2Q2N2/PPP2PPP/RNB1KB1R w KQkq - 3 7|Qc4
rnb1k2r/ppp2ppq/1b3n1p/3pp2P/1P2P1P1/3P1P2/P1PB4/RN1QKBNR w KQkq - 1 10|Nh3
rnb1k2r/1pp1n1p1/3qp3/3P1pBp/2P5/P2B1N2/P4PPP/R2Q1RK1 b kq - 0 12|Qxa3
rn2kb1r/ppp1qppp/4b3/3pP1N1/6n1/1BN5/PP3PPP/R1BQK2R b KQkq - 2 9|Qc5
r2qk2r/ppp1bppp/3p1n2/3Pp1B1/3nP3/2N2B2/PPP2PPP/R2Q1RK1 b kq - 4 9|Nxe4
r1bq1rk1/pn1pn1pp/1p3p2/1N1P4/2B2b2/5NB1/PPP2PPP/R2QR1K1 b - - 4 16|Bxg3
5rk1/1p3p1p/p5p1/8/Bb6/5NP1/4bP2/1R4K1 b - - 3 30|a5
F
ok "amateur games with a comparison ($n)" test "$n" -ge 4
eq "the terms together favour the better move, wrong" "$bad" ""
has "illegal move" "$(con "${G[@]}" "why Ke3")" '^Illegal move: Ke3$'
has "no game moves" "$(con new why)" '^Usage: why <move>, or play a move first$'
finish
