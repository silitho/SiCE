#!/bin/bash
# ARG-05 --book
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-05"
out="$(printf 'uci\nposition startpos\ngo depth 5\n' | sice --book "$DATA/book_e4.bin")"
eq "bestmove" "$(best "$out")" "e2e4"
hasnt "no search" "$out" '^info depth'
finish
