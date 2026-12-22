#!/bin/bash
# BLD-01 and BLD-03 build on this computer, EXT-59 profiles next to the program
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

section "BLD-01, BLD-03 on $OS"
if build release ""; then pass "cmake and build without errors"; else fail "cmake and build without errors" "$CMAKE_OUT"; finish; fi
ok "program sice" test -x "$BUILD_DIR/sice"
eq "it runs bench" "$(bench_of "$BUILD_DIR/sice")" "$BENCH_NODES"
rm -f "$BUILD_DIR/tuner"
if build release tuner; then pass "target tuner"; else fail "target tuner" "$CMAKE_OUT"; fi
ok "program tuner" test -x "$BUILD_DIR/tuner"
for o in Darwin Linux Windows; do [ "$o" = "$OS" ] || skip "BLD-01 on $o"; done

section "EXT-59 profiles"
eq "all files of profiles/ are next to the program" "$(ls "$BUILD_DIR/profiles")" "$(ls "$PROJECT_DIR/profiles")"
has "Personality lists them" "$(echo uci | "$BUILD_DIR/sice" --no-ini)" '^option name Personality type combo default <none> var <none>.* var Tal( |$)'
finish
