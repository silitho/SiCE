#!/bin/bash
# DRW-05 Contempt
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

# depth 4: from depth 5 on DynamicContempt (EXT-60) changes the value
B9="position fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1"
section "DRW-05  B9"
for c in 0:0 50:-50 -30:30; do
    eq "Contempt ${c%:*}" "$(score "$(uci "setoption name Contempt value ${c%:*}" "$B9" "go depth 4")")" "cp ${c#*:}"
done
finish
