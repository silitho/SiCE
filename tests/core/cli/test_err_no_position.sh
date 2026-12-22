#!/bin/bash
# go without position (no own ID in the SPEC)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "go without a position command searches the start position"
out="$(uci "go depth 5" )"
eq "same bestmove as with position startpos" "$(best "$out")" "$(best "$(uci "position startpos" "go depth 5")")"
eq "exactly one bestmove" "$(printf '%s\n' "$out" | grep -c '^bestmove')" "1"
finish
