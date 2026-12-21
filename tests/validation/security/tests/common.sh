#!/bin/bash
# Shared paths and helpers of the security tests. Source this file, do not run it.
#
# Exit codes of every test script: 0 = passed, 77 = skipped (tool missing), anything else = failed.
# Overrides: SICE_PROJECT_DIR (project folder), SICE_ENGINE (engine binary).

SKIP_CODE=77
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Stop with an error if the engine is missing: without it a test proves nothing.
require_engine() {
    if [ ! -x "$ENGINE" ]; then
        echo "Engine nicht gefunden: $ENGINE"
        echo "Bitte zuerst bauen: cmake -B build && cmake --build build"
        exit 1
    fi
}

# uci_run <command>...: run the commands in a UCI session and print everything after uciok.
# Returns non-zero if the engine crashes or hangs.
uci_run() {
    local out rc
    out=$( { echo uci; printf '%s\n' "$@"; echo quit; } | timeout 20 "$ENGINE" 2>&1)
    rc=$?
    printf '%s\n' "$out" | sed '1,/^uciok/d'
    return $rc
}
