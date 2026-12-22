#!/bin/bash
# NFR-04 tactics: 300 WAC positions, 1 s each (5 minutes)
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "NFR-04"
LIMIT=600
out="$(sice epd "$DATA/wac.epd" 1000 2>&1)"
n="$(printf '%s\n' "$out" | sed -nE 's/^Solved: ([0-9]+)\/300.*/\1/p')"
ok "$n of 300 solved, at least 240 (80 %)" test "${n:-0}" -ge 240
finish
