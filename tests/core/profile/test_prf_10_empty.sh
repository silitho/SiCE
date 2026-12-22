#!/bin/bash
# PRF-10 PersonalityFile <empty>
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "PRF-10"
A="$PF $PROJECT_DIR/profiles/tal.txt"
F="position fen r1bqk2r/ppp2ppp/2n2n2/2bpp3/4P3/2NP1N2/PPP1BPPP/R1BQ1RK1 w kq - 0 7"
strip() { sed -n '/^Term/,$p'; }
base="$(uci "$F" eval | strip)"
ok "tal.txt changes eval" test "$(uci "$A" "$F" eval | strip)" != "$base"
if [ "$(uci "$A" "$PF <empty>" "$F" eval | strip)" = "$base" ]; then pass "eval after <empty> equals the default output"; else fail "eval differs after <empty>"; fi
finish
