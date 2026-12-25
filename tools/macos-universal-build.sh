#!/bin/sh
# SiCE – one program for Apple Silicon and Intel Macs (EXT-100).
#
#   tools/macos-universal-build.sh [build-dir] [extra CMake arguments ...]
#
# Builds the engine twice with tools/pgo-build.sh (folders <build-dir>/parts/<name>) and joins
# both with lipo. Result: <build-dir>/sice. Default build folder: build-universal.
# The Intel part is built for x86-64-v2: it runs on every Intel Mac and also under Rosetta, which
# macOS uses when an Intel application starts the program on an Apple Silicon Mac.
# Needs a Mac with Apple Silicon and Rosetta (for the training run of the Intel part).
# Environment: MACOSX_DEPLOYMENT_TARGET (default 13.0), JOBS (default 4).
set -e

SRC=$(cd "$(dirname "$0")/.." && pwd)
BUILD=${1:-"$SRC/build-universal"}
[ $# -gt 0 ] && shift
MACOSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET:-13.0}
export MACOSX_DEPLOYMENT_TARGET

die() { echo "error: $*" >&2; exit 1; }
[ "$(uname -s)" = Darwin ] || die "this build is for macOS only"
arch -arm64 /usr/bin/true 2>/dev/null || die "the universal build needs a Mac with Apple Silicon"
arch -x86_64 /usr/bin/true 2>/dev/null || die "Rosetta is missing: softwareupdate --install-rosetta"

mkdir -p "$BUILD"
BUILD=$(cd "$BUILD" && pwd)

sh "$SRC/tools/pgo-build.sh" "$BUILD/parts/arm64" "$@" \
    -DSICE_ARCH=apple-silicon -DCMAKE_OSX_ARCHITECTURES=arm64
CXXFLAGS="${CXXFLAGS:-} -march=x86-64-v2" sh "$SRC/tools/pgo-build.sh" "$BUILD/parts/x86_64" "$@" \
    -DSICE_ARCH=generic -DCMAKE_OSX_ARCHITECTURES=x86_64

lipo -create "$BUILD/parts/arm64/sice" "$BUILD/parts/x86_64/sice" -output "$BUILD/sice"
[ "$BUILD" = "$SRC" ] || cp -R "$SRC/profiles" "$BUILD/"

echo "== check"
a=$(arch -arm64 "$BUILD/sice" bench | sed -n 's/^Nodes: //p')
x=$(arch -x86_64 "$BUILD/sice" bench | sed -n 's/^Nodes: //p')
echo "bench nodes: arm64 $a, x86_64 $x"
[ -n "$a" ] && [ "$a" = "$x" ] || die "the two parts differ"
echo "== done: $BUILD/sice"
