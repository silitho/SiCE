#!/bin/bash
# EXT-50 swindle mode
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-50"
has "option" "$(printf 'uci\n' | sice)" '^option name Swindle type check default false$'
eq "default: bench unchanged" "$(nodes "$(sice bench)")" "$BENCH_NODES"
if need_syzygy "EXT-50 with KBvKR"; then
    F="8/8/4k3/8/3b4/8/2K5/R7 w - - 0 1"
    S=("setoption name SyzygyPath value $SYZYGY" "setoption name Bitbases value false")
    a="$(uci "${S[@]}" "position fen $F" "go depth 10")"
    b="$(uci "${S[@]}" "setoption name Swindle value true" "position fen $F" "go depth 10")"
    eq "score off" "$(score "$a")" "cp 0"; eq "score on" "$(score "$b")" "cp 0"
    ta="$(info_val "$a" tbhits)"; tb="$(info_val "$b" tbhits)"
    d1="$(printf '%s\n' "$b" | sed -nE 's/^info depth 1 .* tbhits ([0-9]+).*/\1/p' | head -1)"
    eq "on: tbhits stay at the root probes for all depths" "$tb" "$d1"
    ok "on: at most one probe per legal move ($tb), off: $ta" test "$tb" -gt 0 -a "$tb" -le 25
    m="$(best "$b")"
    eq "$m holds the draw" "$(score "$(uci "${S[@]}" "position fen $F moves $m" "go depth 1")")" "cp 0"
fi
finish
