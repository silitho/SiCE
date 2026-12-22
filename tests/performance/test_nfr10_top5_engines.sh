#!/bin/bash
# NFR-10 matches against Stockfish and Arasan. Long run, usage: [games per opponent, 1000] [concurrency, 1]
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

. "$TESTS_DIR/lib/match.sh"
section "NFR-10  10 s + 0.1 s, full strength (the SPEC sets no target, the result is documented)"
for m in sice_vs_stockfish sice_vs_arasan; do
    play $m "${1:-1000}" "${2:-1}" && { [ $MATCH_CODE = 0 ] && pass "$m: all games finished" || fail "$m: match not usable"; }
done
finish
