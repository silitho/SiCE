#!/bin/bash
# EXT-52 why (fingerprint: features/fingerprint)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-52 why"
G=("level depth 10" new force e4 e5)
TERM="[A-Z][A-Za-z -]*[a-z] [+-][0-9]+\.[0-9][0-9]"
out="$(con "${G[@]}" Qh5 why)"
has "why after Qh5" "$out" "^Best: Nf3 [+-][0-9]+\.[0-9]{2}, Qh5: [+-][0-9]+\.[0-9]{2} \(side to move's view\)\$"
line="$(printf '%s\n' "$out" | sed -n 's/^Difference at the end of both lines: //p')"
has "one to six terms" "$line" "^$TERM(, $TERM){0,5}\$"
n="$(printf '%s\n' "$line" | tr ',' '\n' | grep -oE '[0-9]+\.[0-9]{2}')"
eq "terms sorted by size" "$(echo $n)" "$(echo $(printf '%s\n' "$n" | sort -rn))"
ev="$(con new eval)"
miss=""; while IFS= read -r t; do t="$(printf '%s' "$t" | sed -E 's/^ *//; s/ [+-][0-9.]+$//')"; printf '%s\n' "$ev" | grep -Fq "$t" || miss="$miss [$t]"; done <<< "$(printf '%s\n' "$line" | tr ',' '\n')"
eq "names of the terms as in eval, missing" "$miss" ""
b="$(printf '%s\n' "$out" | sed -nE 's/^Best: Nf3 ([+-][0-9.]+), Qh5: ([+-][0-9.]+) .*/\1 \2/p')"
ok "best move has the higher value ($b)" awk "BEGIN{split(\"$b\",v,\" \"); exit !(v[1]+0 > v[2]+0)}"

has "why with a move in the current position" "$(con "${G[@]}" "why Qh5")" '^Best: [A-Za-z0-9+#=-]+ [+-][0-9.]+, Qh5: '
out="$(con "${G[@]}" "why Qh5" fen)"
eq "why changes nothing" "$(printf '%s\n' "$out" | tail -1)" "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2"
has "best move" "$(con "level depth 6" "fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" "why Ra8")" '^Ra8#? is the best move SiCE finds\.$'
has "best move, already played" "$(con "level depth 6" force "fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" Ra8 why)" '^Ra8#? is the best move SiCE finds\.$'
has "illegal move" "$(con "${G[@]}" "why Ke3")" '^Illegal move: Ke3$'
has "no game moves" "$(con new why)" '^Usage: why <move>, or play a move first$'
finish
