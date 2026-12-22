#!/bin/bash
# EVL-06 Syzygy WDL replaces the evaluation
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-06  (values: TB-02)"
if need_syzygy "EVL-06"; then
    out="$(uci "setoption name SyzygyPath value $SYZYGY" "position fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1" "go depth 5")"
    s="$(score "$out")"
    case "$s" in "mate "[1-9]*) pass "B10 is won ($s)" ;; *) ok "B10 is won ($s)" test "${s#cp }" -ge 10000 ;; esac
    ok "tbhits" test "$(info_val "$out" tbhits)" -gt 0
fi
finish
