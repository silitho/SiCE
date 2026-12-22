#!/bin/bash
# EXT-19 PGO build
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

section "EXT-19"
if configure "$TMP/foo" -DSICE_PGO=FOO; then fail "SICE_PGO=FOO stops cmake" "$CMAKE_OUT"
else has "SICE_PGO=FOO stops cmake with a message" "$CMAKE_OUT" 'SICE_PGO'; fi
configure "$TMP/std"; has "SICE_PGO is off by default" "$(cat "$TMP/std/CMakeCache.txt")" '^SICE_PGO:[A-Z]+=OFF$'
has "target profile-build" "$(cmake --build "$TMP/std" --target help 2>&1)" 'profile-build'
if command -v clang++ >/dev/null 2>&1; then
    if configure "$TMP/use" -DSICE_PGO=USE -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++; then fail "USE with Clang without sice.profdata stops cmake" "$CMAKE_OUT"
    else has "USE with Clang without sice.profdata stops cmake" "$CMAKE_OUT" 'profdata'; fi
else skip "USE with Clang: clang++ is not installed"; fi

out="$(bash "$PROJECT_DIR/tools/pgo-build.sh" "$CHECKS/pgo" 2>&1)"; rc=$?
eq "tools/pgo-build.sh: exit code" "$rc" 0
[ $rc -eq 0 ] || printf '%s\n' "$out" | tail -15
if [ -x "$CHECKS/pgo/sice" ]; then eq "same bench nodes as the normal build" "$(bench_of "$CHECKS/pgo/sice")" "$BENCH_NODES"
else fail "the script leaves $CHECKS/pgo/sice"; fi
finish
