#!/bin/bash
# BLD-01, BLD-05, EXT-59: the same bench with every compiler and CPU target that this computer offers
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

archs="native generic"
case "$OS $(uname -m)" in "Darwin arm64") archs="$archs apple-silicon" ;; *x86_64|*amd64) archs="$archs x86-64-avx2" ;; esac
section "BLD-05"
for cc in g++ clang++; do
    if ! command -v $cc >/dev/null 2>&1; then skip "$cc is not installed"; continue; fi
    # on macOS g++ is another name of clang++
    if [ $cc = g++ ] && $cc --version 2>&1 | grep -qi clang; then skip "g++ is clang here"; continue; fi
    for a in $archs; do
        if build "$cc-$a" sice "-DCMAKE_CXX_COMPILER=$cc" "-DSICE_ARCH=$a"; then eq "$cc, $a: bench" "$(bench_of "$BUILD_DIR/sice")" "$BENCH_NODES"
        else fail "$cc, $a: build" "$CMAKE_OUT"; fi
    done
done

section "BLD-01  sice.exe for Windows, built with MinGW-w64 and started with Wine"
w=x86_64-w64-mingw32-g++-posix; command -v $w >/dev/null 2>&1 || w=x86_64-w64-mingw32-g++
if ! command -v $w >/dev/null 2>&1; then skip "MinGW-w64 is not installed"
elif build windows sice -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_SYSTEM_PROCESSOR=AMD64 "-DCMAKE_CXX_COMPILER=$w" -DSICE_ARCH=x86-64-avx2 "-DCMAKE_EXE_LINKER_FLAGS=-static"; then
    pass "cmake and build without errors"; ok "program sice.exe" test -f "$BUILD_DIR/sice.exe"
    if command -v wine >/dev/null 2>&1; then
        mkdir "$TMP/wine"
        win() { env -i HOME="$TMP/wine" PATH="$PATH" WINEDEBUG=-all wine "$BUILD_DIR/sice.exe" --no-ini "$@" 2>/dev/null | tr -d '\r'; }
        has "version" "$(win --version)" '^SiCE [0-9]'
        eq "bench" "$(nodes "$(win bench)")" "$BENCH_NODES"
        eq "perft 5" "$(nodes "$(win perft 5)")" 4865609
    else skip "Wine is not installed, sice.exe not started"; fi
else fail "build for Windows" "$CMAKE_OUT"; fi
skip "MSVC and a real Windows"
finish
