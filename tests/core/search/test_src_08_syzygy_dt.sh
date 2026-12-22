#!/bin/bash
# SRC-08 Syzygy DTZ at the root, WDL in the search
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "SRC-08  (values: TB-02, TB-03)"
if need_syzygy "SRC-08"; then
    T="setoption name SyzygyPath value $SYZYGY"
    m="$(best "$(uci "$T" "position fen 8/8/8/8/8/8/k7/4K2R w - - 88 100" "go depth 10")")"
    has "DTZ at the root: B11" "$m" '^(h1h3|e1d2)$'
    # KQK with a black pawn on the board: more pieces than a root position of KQK
    out="$(uci "$T" "setoption name SyzygyProbeLimit value 3" "setoption name Bitbases value false" "position fen 8/8/8/8/8/1p6/k7/4K2Q w - - 0 1" "go depth 8")"
    ok "WDL in the search below a root with more pieces" test "$(info_val "$out" tbhits)" -gt 0
fi
finish
