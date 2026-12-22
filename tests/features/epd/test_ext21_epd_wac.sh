#!/bin/bash
# EXT-21 epd with the 300 WAC positions
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-21  sice epd wac.epd 100"
LIMIT=120
out="$(sice epd "$DATA/wac.epd" 100 2>&1)"; eq "exit code" "$?" "0"
has "Solved: n/300 ($(printf '%s\n' "$out" | grep '^Solved'))" "$out" '^Solved: [0-9]+/300 '
hasnt "no faulty line" "$out" 'info string error'
finish
