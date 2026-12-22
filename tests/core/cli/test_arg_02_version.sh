#!/bin/bash
# ARG-02 --version, VER-01
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-02, VER-01"
out="$("$ENGINE" --version)"; rc=$?
eq "exit code" "$rc" "0"
eq "same as id name" "$out" "$(printf 'uci\n' | sice | sed -n 's/^id name //p')"
eq "-v prints the same" "$("$ENGINE" -v)" "$out"
eq "version of CMakeLists.txt" "$out" "SiCE $(sed -nE 's/^project\(.*VERSION ([0-9.]+).*/\1/p; s/^ *VERSION ([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' "$PROJECT_DIR/CMakeLists.txt" | head -1)"
finish
