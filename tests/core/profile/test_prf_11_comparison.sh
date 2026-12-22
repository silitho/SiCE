#!/bin/bash
# PRF-01, PRF-05 profiles give different play (no own ID in the SPEC)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-05  different profiles, different evaluation"
F="position fen r1bqk2r/ppp2ppp/2n2n2/2bpp3/4P3/2NP1N2/PPP1BPPP/R1BQ1RK1 w kq - 0 7"
for p in alekhine tal petrosian swapper grumpy; do white_eval "$(uci "$PF $PROJECT_DIR/profiles/$p.txt" "$F" eval)"; done > "$TMP/e"
eq "five profiles were read" "$(grep -c . "$TMP/e")" "5"
ok "at least four different evaluations ($(tr '\n' ' ' < "$TMP/e"))" test "$(sort -u "$TMP/e" | wc -l)" -ge 4
section "PRF-02  loading one after the other leaves nothing behind"
a="$(white_eval "$(uci "$PF $PROJECT_DIR/profiles/tal.txt" "$F" eval)")"
eq "alekhine, then tal = tal" "$(white_eval "$(uci "$PF $PROJECT_DIR/profiles/alekhine.txt" "$PF $PROJECT_DIR/profiles/tal.txt" "$F" eval)")" "$a"
finish
