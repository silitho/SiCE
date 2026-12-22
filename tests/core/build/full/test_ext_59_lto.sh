#!/bin/bash
# EXT-59 link time optimization, BLD-05 generic (sanitizer builds: validation/security)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

section "EXT-59, BLD-05"
b() {
    local t="$1" n="$2"; shift 2
    if build "$n" sice "$@"; then eq "$t: bench" "$(bench_of "$BUILD_DIR/sice")" "$BENCH_NODES"; else fail "$t: build" "$CMAKE_OUT"; fi
}
b "SICE_LTO=ON" lto-on -DSICE_LTO=ON
b "SICE_LTO=OFF" lto-off -DSICE_LTO=OFF
b "SICE_ARCH=generic" generic -DSICE_ARCH=generic
configure "$TMP/std"; has "SICE_LTO is on by default" "$(cat "$TMP/std/CMakeCache.txt")" '^SICE_LTO:BOOL=ON$'
skip "the same bench signature on all platforms: only in the CI"
finish
