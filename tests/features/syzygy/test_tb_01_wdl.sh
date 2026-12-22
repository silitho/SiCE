#!/bin/bash
# TB-01 to TB-04 Syzygy tablebases
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "TB-01  wrong path"
out="$(uci "setoption name SyzygyPath value /gibtsnicht" "position startpos" "go depth 4")"
has "message" "$out" '^info string error: no Syzygy tables found in /gibtsnicht$'
hasnt "tablebases stay off" "$out" 'tbhits [1-9]'
section "TB-04  no SyzygyPath"
out="$(uci "setoption name Bitbases value false" "position fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1" "go depth 8")"
has "tbhits 0" "$out" ' tbhits 0 '; hasnt "no other value" "$out" ' tbhits [1-9]'
section "TB-01 to TB-03  with tables"
if need_syzygy "TB-01, TB-02, TB-03"; then
    T="setoption name SyzygyPath value $SYZYGY"
    out="$(uci "$T")"
    n="$(ls "${SYZYGY%%:*}" | grep -oE '^[KQRBNP]+v[KQRBNP]+\.rtbw' | tr -d 'v' | sed 's/\.rtbw//' | awk '{if(length($0)>m)m=length($0)} END{print m}')"
    has "TB-01: message with max $n" "$out" "^info string syzygy: [0-9]+ tables, max $n pieces\$"
    out="$(uci "$T" "position fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1" "go depth 5")"
    ok "TB-02: tbhits > 0" test "$(info_val "$out" tbhits)" -gt 0
    s="$(score "$out")"
    case "$s" in "mate "[1-9]*) pass "TB-02: B10 ($s)" ;; *) ok "TB-02: B10 ($s)" test "${s#cp }" -ge 10000 ;; esac
    has "TB-03: B11" "$(best "$(uci "$T" "position fen 8/8/8/8/8/8/k7/4K2R w - - 88 100" "go depth 10")")" '^(h1h3|e1d2)$'
fi
finish
