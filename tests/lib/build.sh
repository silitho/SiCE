#!/bin/bash
# Builds for the tests in core/build. Source it after common.sh.
#
# Every variant has its own folder below build/checks and is kept, so that a second run only builds what changed.
CHECKS="$PROJECT_DIR/build/checks"
JOBS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)
OS="$(uname -s)"

# configure <folder> [cmake options] : output in CMAKE_OUT, returns the exit code of cmake
configure() { local d="$1"; shift; CMAKE_OUT="$(cmake -S "$PROJECT_DIR" -B "$d" -DCMAKE_BUILD_TYPE=Release "$@" 2>&1)"; }

# build <name> <targets> [cmake options] : BUILD_DIR, returns 0 if everything was built
build() {
    local targets="$2"; BUILD_DIR="$CHECKS/$1"; shift 2
    configure "$BUILD_DIR" "$@" || return 1
    # shellcheck disable=SC2086
    CMAKE_OUT="$(cmake --build "$BUILD_DIR" --config Release --parallel "$JOBS" ${targets:+--target $targets} 2>&1)"
}
bench_of() { nodes "$("$1" --no-ini bench 2>&1)"; }

# Every variant is built from a copy of the sources in build/checks/switches; the working tree stays as it is.
# variant <name> <new value> <switch...> : builds sice with the switches set to true or false, PROG is the program
# PATCH=<sed script> variant ... : also changes src/search.cpp of the copy; fails if the script changes nothing
variant() {
    local d="$CHECKS/switches/$1" v="$2" s n; shift 2
    rm -rf "$d/source"; mkdir -p "$d/source"
    (cd "$PROJECT_DIR" && cp -R CMakeLists.txt src include external profiles tools "$d/source/") || return 1
    for s in "$@"; do
        n="$(cat "$d"/source/src/* | grep -cE "constexpr bool $s = (true|false);")"
        [ "$n" = 1 ] || { CMAKE_OUT="switch $s found $n times"; return 1; }
        for f in "$d"/source/src/*; do
            if grep -q "constexpr bool $s = " "$f"; then sed -E "s/(constexpr bool $s = )(true|false);/\1$v;/" "$f" > "$f.new" && mv "$f.new" "$f"; fi
        done
    done
    if [ -n "${PATCH:-}" ]; then
        s="$d/source/src/search.cpp"; sed -E "$PATCH" "$s" > "$s.new"
        cmp -s "$s" "$s.new" && { CMAKE_OUT="the patch does not match src/search.cpp"; return 1; }
        mv "$s.new" "$s"
    fi
    CMAKE_OUT="$(cmake -S "$d/source" -B "$d/build" -DCMAKE_BUILD_TYPE=Release 2>&1 && cmake --build "$d/build" --parallel "$JOBS" --target sice 2>&1)" || return 1
    PROG="$d/build/sice"
}
state() { sed -nE "s/.*constexpr bool $1 = (true|false);.*/\1/p" "$PROJECT_DIR"/src/*; }

if ! command -v cmake >/dev/null 2>&1; then skip "cmake is not installed"; finish; fi
