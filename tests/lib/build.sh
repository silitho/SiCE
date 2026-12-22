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

if ! command -v cmake >/dev/null 2>&1; then skip "cmake is not installed"; finish; fi
