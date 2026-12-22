#!/bin/bash
# ME-91 (NFR-10) 200 games against Arasan. Long run, usage: [games, 200] [concurrency, 1]
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

. "$TESTS_DIR/lib/match.sh"
section "ME-91  10 s + 0.1 s, full strength"
play sice_vs_arasan "${1:-200}" "${2:-1}" && { [ $MATCH_CODE = 0 ] && pass "all games finished" || fail "match not usable"; }
finish
