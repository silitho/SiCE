#!/bin/bash
# PRF-06 PawnStructure has no effect
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-06"
F="r1bqkb1r/pp3ppp/2p1pn2/3p4/2PP4/2N1P3/PP3PPP/R1BQKBNR w KQkq - 0 6"
printf 'setoption name PawnStructure value 300\n' > "$TMP/p.txt"
strip() { grep -E '^[A-Z].* -?[0-9]+$|^Eval|^Piece'; }
a="$(uci "position fen $F" eval | strip)"; b="$(uci "$PF $TMP/p.txt" "position fen $F" eval | strip)"
ok "eval has output" test -n "$a"
if [ "$a" = "$b" ]; then pass "eval is unchanged"; else fail "eval changed" "$b"; fi
printf 'setoption name PawnValueMg value 90\n' > "$TMP/q.txt"
if [ "$a" != "$(uci "$PF $TMP/q.txt" "position fen $F" eval | strip)" ]; then pass "PawnValueMg does change it (cross-check)"; else fail "PawnValueMg changes nothing"; fi
finish
