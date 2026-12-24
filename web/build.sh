#!/bin/sh
# SiCE – browser build (WebAssembly, ME-386). Needs Emscripten (emcc) in the PATH.
# Usage: web/build.sh [output folder], default build-web
# Writes worker.js, sice.js and sice.wasm (with the profiles), used by website/src/play.js.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
out=${1:-"$root/build-web"}
mkdir -p "$out/obj"
version=$(sed -n 's/^project(SiCE VERSION \([0-9.]*\).*/\1/p' "$root/CMakeLists.txt")
flags="-std=c++17 -O3 -flto -msimd128 -fwasm-exceptions -DSICE_VERSION=\"$version\" -I$root/include -I$root/src -I$root/external/fathom"

for f in "$root"/src/*.cpp "$root/web/web.cpp"; do
    case "$f" in */main.cpp) continue ;; esac
    echo "$f"
done | xargs -P "$(getconf _NPROCESSORS_ONLN)" -I{} sh -c 'em++ $2 -c "$1" -o "$3/obj/$(basename "$1" .cpp).o"' _ {} "$flags" "$out"

# The search needs a large stack (see src/nativethread.h) and runs on the only thread.
em++ $flags "$out"/obj/*.o -o "$out/sice.js" \
    -sENVIRONMENT=worker,node -sMODULARIZE -sEXPORT_NAME=createSice \
    -sSTACK_SIZE=16MB -sINITIAL_MEMORY=128MB -sALLOW_MEMORY_GROWTH \
    -sEXPORTED_RUNTIME_METHODS=ccall --embed-file "$root/profiles@/profiles"
cp "$root/web/worker.js" "$out/"
ls -l "$out"/*.js "$out"/*.wasm
