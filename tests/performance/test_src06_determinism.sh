#!/bin/bash
# SRC-06 determinism
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "SRC-06  go depth 12, first 20 positions of Anhang C, SiCE is started anew for each search"
bad=0; n=0
while IFS= read -r line; do
    fen="$(echo "$line" | cut -d' ' -f1-4) 0 1"
    run() { uci "setoption name RandomSeed value 1" "position fen $fen" "go depth 12"; }
    a="$(run)"; b="$(run)"; n=$((n + 1))
    if [ -z "$(best "$a")" ] || [ "$(best "$a") $(info_val "$a" nodes)" != "$(best "$b") $(info_val "$b" nodes)" ]; then bad=$((bad + 1)); echo "        differs: $fen"; fi
done < <(grep -v '^#' "$DATA/wac.epd" | head -20)
eq "positions with a different bestmove or node count (of $n)" "$bad/$n" "0/20"
finish
