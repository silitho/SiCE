#!/bin/bash
# EVL-03 default values
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-03"
out="$(sice eval)"
eq "Material in the start position" "$(term "$out" Material mg) $(term "$out" Material eg)" "0 0"
has "piece values" "$out" 'Piece values Mg/Eg: P 67/126 +N 500/378 +B 528/410 +R 487/716 +Q 1114/1103 '
finish
