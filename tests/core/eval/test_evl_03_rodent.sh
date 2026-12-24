#!/bin/bash
# EVL-03 default values
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-03"
out="$(sice eval)"
eq "Material in the start position" "$(term "$out" Material mg) $(term "$out" Material eg)" "0 0"
has "piece values" "$out" 'Piece values Mg/Eg: P 71/120 +N 501/383 +B 503/410 +R 456/705 +Q 1058/1130 '
finish
