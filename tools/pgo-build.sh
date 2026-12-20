#!/bin/sh
# SiCE – profile-guided build (FR-106).
#
#   tools/pgo-build.sh [build-dir] [extra CMake arguments ...]
#
# 1. builds an instrumented engine (SICE_PGO=GENERATE),
# 2. runs `sice bench` as the training run,
# 3. merges the profile (Clang/AppleClang: llvm-profdata),
# 4. rebuilds the engine with the profile (SICE_PGO=USE) and checks it with `bench`.
# Default build folder: build-pgo next to this script's parent folder. GCC and Clang only.
set -e

SRC=$(cd "$(dirname "$0")/.." && pwd)
BUILD=${1:-"$SRC/build-pgo"}
[ $# -gt 0 ] && shift
PGO_DIR="$BUILD/pgo"
JOBS=${JOBS:-4}

echo "== SiCE PGO build in $BUILD"
mkdir -p "$PGO_DIR"
# Old profile data would mix with the new run.
find "$PGO_DIR" -type f \( -name '*.gcda' -o -name '*.profraw' -o -name '*.profdata' \) -exec rm -f {} +

echo "== 1/4 instrumented build"
cmake -S "$SRC" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release -DSICE_PGO=GENERATE -DSICE_PGO_DIR="$PGO_DIR" "$@"
cmake --build "$BUILD" --target sice -j "$JOBS"

echo "== 2/4 training run (bench)"
"$BUILD/sice" bench > /dev/null

if ls "$PGO_DIR"/*.profraw > /dev/null 2>&1; then
    echo "== 3/4 merging the Clang profile"
    if command -v xcrun > /dev/null 2>&1 && xcrun --find llvm-profdata > /dev/null 2>&1; then
        PROFDATA="xcrun llvm-profdata"
    elif command -v llvm-profdata > /dev/null 2>&1; then
        PROFDATA="llvm-profdata"
    else
        PROFDATA=$(ls /usr/bin/llvm-profdata-* /usr/local/bin/llvm-profdata* 2>/dev/null | sort -V | tail -1)
    fi
    if [ -z "$PROFDATA" ]; then
        echo "error: llvm-profdata not found (needed for Clang PGO)" >&2
        exit 1
    fi
    $PROFDATA merge -output="$PGO_DIR/sice.profdata" "$PGO_DIR"/*.profraw
else
    echo "== 3/4 GCC profile written (nothing to merge)"
fi

echo "== 4/4 optimised build"
cmake -S "$SRC" -B "$BUILD" -DSICE_PGO=USE
cmake --build "$BUILD" --target sice -j "$JOBS"

echo "== check"
"$BUILD/sice" bench | tail -3
echo "== done: $BUILD/sice"
