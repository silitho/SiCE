#!/bin/bash
# EXT-27 SyzygyProbeLimit, SyzygyProbeDepth, Syzygy50MoveRule
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-27  options"
out="$(printf 'uci\n' | sice)"
has "SyzygyProbeLimit" "$out" '^option name SyzygyProbeLimit type spin default 7 min 0 max 7$'
has "SyzygyProbeDepth" "$out" '^option name SyzygyProbeDepth type spin default 1 min 1 max 100$'
has "Syzygy50MoveRule" "$out" '^option name Syzygy50MoveRule type check default true$'
section "EXT-27  KQvKR"
if need_syzygy "EXT-27"; then
    B=("setoption name SyzygyPath value $SYZYGY" "setoption name Bitbases value false")
    P=("position fen 8/8/8/3k4/8/3r4/8/KQ6 w - - 0 1" "go depth 10")
    out="$(uci "${B[@]}" "${P[@]}")"; s="$(score "$out")"
    ok "default: tbhits > 0" test "$(info_val "$out" tbhits)" -gt 0
    case "$s" in "mate "[1-9]*) pass "default: win ($s)" ;; *) ok "default: win ($s)" test "${s#cp }" -ge 10000 ;; esac
    out="$(uci "${B[@]}" "setoption name SyzygyProbeLimit value 0" "${P[@]}")"
    hasnt "limit 0: tbhits 0" "$out" ' tbhits [1-9]'
    s="$(score "$(uci "${B[@]}" "setoption name SyzygyProbeLimit value 3" "${P[0]}" "go depth 1")")"
    ok "limit 3: no tablebase value at the root ($s)" test "${s%% *}" = cp -a "${s#cp }" -lt 10000
fi
finish
