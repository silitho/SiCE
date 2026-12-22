#!/bin/bash
# BLD-02 cmake option SICE_ARCH (only configured here, not built)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

section "BLD-02"
fits="native generic"
case "$OS $(uname -m)" in
    "Darwin arm64") fits="$fits apple-silicon"; no="x86-64-avx2" ;;
    *x86_64|*amd64) fits="$fits x86-64-avx2"; no="apple-silicon" ;;
    *) no="apple-silicon x86-64-avx2" ;;
esac
for a in $fits; do
    if configure "$TMP/$a" "-DSICE_ARCH=$a"; then pass "$a"; else fail "$a" "$CMAKE_OUT"; fi
done
for a in $no; do skip "$a does not fit this computer"; done
configure "$TMP/std"
eq "default" "$(sed -n 's/^SICE_ARCH:[A-Z]*=//p' "$TMP/std/CMakeCache.txt")" native
if configure "$TMP/unknown" -DSICE_ARCH=gibtsnicht; then fail "unknown value stops cmake" "$CMAKE_OUT"
else has "unknown value stops cmake with a message" "$CMAKE_OUT" 'SICE_ARCH'; fi
# without MSVC here: the variable that cmake sets for MSVC is set by hand
if configure "$TMP/msvc" -DSICE_ARCH=apple-silicon -DMSVC=1; then fail "MSVC (simulated) with apple-silicon stops cmake" "$CMAKE_OUT"
else has "MSVC (simulated) with apple-silicon stops cmake with a message" "$CMAKE_OUT" 'apple-silicon.*MSVC|MSVC.*apple-silicon'; fi
skip "MSVC itself: needs Windows"
finish
