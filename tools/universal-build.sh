#!/bin/sh
# SiCE – one program for all x86-64 processors (FR-179).
#
#   tools/universal-build.sh [build-dir] [extra CMake arguments ...]
#
# 1. builds the engine for x86-64-avx2 and for generic, each with tools/pgo-build.sh and the
#    same flags as a separate program (folders <build-dir>/parts/<name>),
# 2. links each engine into one object file with private names,
# 3. links both with tools/universal/launcher.cpp, which picks the engine at start,
# 4. checks that both engines give the same bench node count.
# Result: <build-dir>/sice (sice.exe for Windows). Default build folder: build-universal.
#
# Needs GCC 12 or newer and GNU binutils (Linux, or MinGW-w64 for Windows). With PGO the
# computer must support AVX2 itself, because the training run executes both engines.
# Environment: CXX (default g++), JOBS (default 4), PGO=0 builds without a training run,
# CHECK=0 skips step 4 (cross builds).
set -e

SRC=$(cd "$(dirname "$0")/.." && pwd)
BUILD=${1:-"$SRC/build-universal"}
[ $# -gt 0 ] && shift
JOBS=${JOBS:-4}
CXX=${CXX:-g++}
export CXX JOBS

die() { echo "error: $*" >&2; exit 1; }

MACROS=$(echo | "$CXX" -dM -E -x c++ -) || die "compiler $CXX not found"
has() { echo "$MACROS" | grep -q "^#define $1 "; }
if has __clang__ || ! has __GNUC__; then die "the universal build needs GCC ($CXX is another compiler)"; fi
has __x86_64__ || die "the universal build is for x86-64 only"
[ "$(echo "$MACROS" | sed -n 's/^#define __GNUC__ //p')" -ge 12 ] || die "the universal build needs GCC 12 or newer"
OBJCOPY=$("$CXX" -print-prog-name=objcopy)
NM=$("$CXX" -print-prog-name=nm)
OBJDUMP=$("$CXX" -print-prog-name=objdump)

EXE=sice
CTORS=.init_array
PLATFORM="-pthread"
if has _WIN32; then
    EXE=sice.exe
    CTORS=.ctors
    # GCC does not align the stack for AVX on Windows (GCC bug 54412): use unaligned moves.
    PLATFORM="-static -DNOMINMAX -Wa,-muse-unaligned-vector-move"
    export CXXFLAGS="${CXXFLAGS:-} -Wa,-muse-unaligned-vector-move"
fi

mkdir -p "$BUILD"
BUILD=$(cd "$BUILD" && pwd)
# Git Bash on Windows: the compiler cannot read paths like /c/... inside the .rsp files.
if command -v cygpath > /dev/null 2>&1; then
    SRC=$(cygpath -m "$SRC")
    BUILD=$(cygpath -m "$BUILD")
fi

# part <name> <SICE_ARCH> <compiler flag> [CMake arguments ...]
part() {
    name=$1
    arch=$2
    march=$3
    shift 3
    dir="$BUILD/parts/$name"
    obj="$BUILD/parts/$name.o"
    flags="-O3 -DNDEBUG -std=c++17 $march -flto=$JOBS -fno-fat-lto-objects"

    echo "== SiCE universal build: engine $arch"
    # No object files of removed sources may stay in the folder.
    rm -rf "$dir"
    if [ "${PGO:-1}" = 0 ]; then
        cmake -S "$SRC" -B "$dir" -DCMAKE_BUILD_TYPE=Release "$@" -DSICE_ARCH="$arch"
        cmake --build "$dir" --target sice -j "$JOBS"
    else
        sh "$SRC/tools/pgo-build.sh" "$dir" "$@" -DSICE_ARCH="$arch"
        flags="$flags -fprofile-use=$dir/pgo -fprofile-correction -Wno-missing-profile"
    fi

    # main gets its own name; externally_visible keeps it (and all it calls) with -fwhole-program.
    # shellcheck disable=SC2086
    "$CXX" $flags $PLATFORM -I"$SRC/include" -I"$SRC/src" -I"$SRC/external/fathom" \
        "-Dmain=__attribute__((externally_visible)) sice_main_$name" \
        -c "$SRC/src/main.cpp" -o "$BUILD/parts/$name-main.o"

    # Link-time optimisation over the whole engine, as in the separate program.
    find "$dir/CMakeFiles/sice.dir/src" -type f \( -name '*.o' -o -name '*.obj' \) ! -name 'main.cpp.*' \
        | sort | sed 's/.*/"&"/' > "$BUILD/parts/$name.rsp"
    # shellcheck disable=SC2086
    "$CXX" $flags $PLATFORM -r -nostdlib -fwhole-program -flinker-output=nolto-rel -o "$obj" \
        "$BUILD/parts/$name-main.o" "@$BUILD/parts/$name.rsp" "$dir/libsice_core.a" "$dir/libfathom.a"

    # Private names: otherwise the linker would merge equal functions of both engines, and AVX2
    # code would end up in the generic one. Only the entry point keeps its name.
    "$NM" -g --defined-only "$obj" | tr -d '\r' | awk -v p="sice_$name." -v entry="sice_main_$name" \
        'NF >= 2 && index($NF, entry) == 0 { print $NF, p $NF }' | sort -u > "$BUILD/parts/$name.syms"
    # Without the flag link_once the Windows linker keeps equally named .rdata$ sections of both.
    "$OBJCOPY" --redefine-syms="$BUILD/parts/$name.syms" --rename-section "$CTORS=sice_init_$name" \
        --set-section-flags '.rdata$*=alloc,load,readonly,data' "$obj"
    # Constructors in any other section would run at start on every processor.
    if "$OBJDUMP" -h "$obj" | grep -E ' \.(ctors|init_array|preinit_array)'; then
        die "engine $arch: global constructors outside of sice_init_$name"
    fi
}

part avx2 x86-64-avx2 -march=x86-64-v3 "$@"
part generic generic "" "$@"

echo "== SiCE universal build: linking both engines"
# Windows: the application manifest (EXT-102) belongs to the finished program.
RES=
if has _WIN32; then
    RES="$BUILD/parts/manifest.o"
    "$("$CXX" -print-prog-name=windres)" -I "$SRC/src/windows" "$SRC/src/windows/sice.rc" -o "$RES"
fi
# shellcheck disable=SC2086
"$CXX" -O2 -std=c++17 $PLATFORM -o "$BUILD/$EXE" "$SRC/tools/universal/launcher.cpp" \
    "$BUILD/parts/avx2.o" "$BUILD/parts/generic.o" $RES ${LDFLAGS:-}
[ "$BUILD" = "$SRC" ] || cp -R "$SRC/profiles" "$BUILD/"

if [ "${CHECK:-1}" != 0 ]; then
    echo "== check"
    a=$(SICE_CPU=x86-64-avx2 "$BUILD/$EXE" bench | tr -d '\r' | sed -n 's/^Nodes: //p')
    g=$(SICE_CPU=generic "$BUILD/$EXE" bench | tr -d '\r' | sed -n 's/^Nodes: //p')
    echo "bench nodes: $("$BUILD/$EXE" --cpu | tr -d '\r') $a, generic $g"
    [ -n "$a" ] && [ "$a" = "$g" ] || die "the engines differ"
fi
echo "== done: $BUILD/$EXE"
