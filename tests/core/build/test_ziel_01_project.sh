#!/bin/bash
# ZIEL-01 C++17 without a neural network, ZIEL-03 name and licence, VER-01 and VER-02 changelog
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"
P="$PROJECT_DIR"

section "ZIEL-01"
if configure "$TMP/b" -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -G "Unix Makefiles"; then
    all="$(grep -c '"command"' "$TMP/b/compile_commands.json")"
    ok "compile commands found" test "$all" -gt 5
    eq "every file is compiled as C++17" "$(grep '"command"' "$TMP/b/compile_commands.json" | grep -cE -- '-std=(c|gnu)\+\+17')" "$all"
else fail "cmake" "$CMAKE_OUT"; fi
files="$(find "$P/src" "$P/include" "$P/external" "$P/profiles" "$P/books" -type f 2>/dev/null)"
hasnt "no network file" "$files" '\.(nnue|onnx|pt|pb|net)$'
# the program alone, in an empty folder, evaluates with named terms
mkdir "$TMP/alone"; cp "$ENGINE" "$TMP/alone/sice"
out="$(cd "$TMP/alone" && printf 'eval\nquit\n' | ./sice --no-ini 2>&1)"
for t in Material "Piece-square tables" Mobility "King safety" "Pawn structure"; do has "eval without other files: $t" "$out" "^$t "; done
s="$(term "$out" Total)"; ok "small evaluation of the start position ($s)" test "${s:-999}" -ge -60 -a "${s:-999}" -le 60

section "ZIEL-03"
has "id name" "$(uci)" '^id name SiCE [0-9]+\.[0-9]+\.[0-9]+$'
has "CMake project" "$(cat "$P/CMakeLists.txt")" '^project\(SiCE '
# text of the GPL-3 as published by the FSF, independent of line breaks and blanks
sum="$(python3 -c "import sys,hashlib;print(hashlib.sha256(' '.join(open(sys.argv[1],encoding='utf-8').read().split()).encode()).hexdigest())" "$P/LICENSE")"
eq "LICENSE is the text of the GPL-3" "$sum" "972a178adadacfbdddec346b16d45fd4ed9937ec5e4a5bb46d8685ba4e73a0b1"
for f in README.md README_de.md; do has "$f names the licence" "$(cat "$P/$f")" 'GPL-3.*LICENSE'; done

section "VER-01, VER-02"
v="$(sed -nE 's/^project\(SiCE VERSION ([0-9.]+).*/\1/p' "$P/CMakeLists.txt")"
eq "version of the program" "$(sice --version | awk '{print $2}')" "$v"
if [ -f "$P/docs/CHANGELOG.md" ]; then
    has "CHANGELOG has an entry for $v" "$(cat "$P/docs/CHANGELOG.md")" "^#+ .*${v//./\\.}"
    has "CHANGELOG names the node count of bench" "$(cat "$P/docs/CHANGELOG.md")" "$BENCH_NODES"
else skip "VER-02: docs/CHANGELOG.md is not versioned and not in this folder"; fi
skip "VER-02: whether every visible change is described needs a reader"
finish
