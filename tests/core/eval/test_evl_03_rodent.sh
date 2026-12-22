#!/bin/bash
# EVL-03 default values
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-03"
out="$(sice eval)"
eq "Material in the start position" "$(term "$out" Material mg) $(term "$out" Material eg)" "0 0"
has "piece values" "$out" 'Piece values Mg/Eg: P 65/110 +N 396/362 +B 421/377 +R 456/670 +Q 1165/980 '
finish
