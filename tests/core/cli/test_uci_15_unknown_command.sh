#!/bin/bash
# UCI-15 unknown commands, same check as core/uci/test_uci_15_unknown.sh plus console mode
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "UCI-15"
out="$(uci foo "xyz 1 2" isready)"
has "foo" "$out" '^info string unknown command: foo$'
has "xyz 1 2" "$out" '^info string unknown command: xyz 1 2$'
eq "still answers isready" "$(printf '%s\n' "$out" | tail -1)" "readyok"
section "CLI-02  an unknown word in console mode is an illegal move"
out="$(con new foo fen)"
has "message" "$out" '^Illegal move: foo$'
eq "position stays" "$(printf '%s\n' "$out" | tail -1)" "$STARTFEN"
finish
