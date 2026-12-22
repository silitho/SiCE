#!/bin/bash
# DRW-03 insufficient material
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "DRW-03  score cp 0 at go depth 10"
while IFS='|' read -r fen name; do
    eq "$name" "$(score "$(uci "position fen $fen" "go depth 10")")" "cp 0"
done <<'T'
8/8/8/4k3/8/8/8/4K2N w - - 0 1|B9, knight against king
8/8/8/4k3/8/8/8/4K3 w - - 0 1|king against king
8/8/8/4k3/8/8/8/4KB2 w - - 0 1|bishop against king
8/8/8/3bk3/8/8/8/4KB2 w - - 0 1|bishops on the same colour (d5, f1)
T
finish
