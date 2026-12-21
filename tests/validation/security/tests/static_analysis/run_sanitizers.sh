#!/bin/bash
# Test: STAT-003/004/005 - AddressSanitizer, UndefinedBehaviorSanitizer, ThreadSanitizer
#
# Builds SiCE with each sanitizer (build/sanitizer-<name>, SPEC EXT-59) and runs normal and
# invalid UCI input. Fails on any sanitizer report, crash, timeout or missing answer.
# MemorySanitizer (STAT-006) is not run: it needs clang on Linux and a C++ standard library built
# with MemorySanitizer, otherwise it reports errors that do not exist.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common.sh"

PASSED=0
FAILED=0
JOBS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)

# run_case <name> <expected text> <uci command>...
run_case() {
    local name="$1" expected="$2" out rc
    shift 2
    out=$( { echo uci; printf '%s\n' "$@"; echo quit; } | timeout 120 "$SAN_ENGINE" 2>&1)
    rc=$?
    if [ $rc -eq 0 ] && grep -q "$expected" <<< "$out" &&
       ! grep -qE "ERROR: AddressSanitizer|runtime error:|WARNING: ThreadSanitizer|LeakSanitizer" <<< "$out"; then
        echo "  PASS: $name"
        PASSED=$((PASSED + 1))
    else
        echo "  FAIL: $name (exit code $rc)"
        grep -E -A12 "Sanitizer|runtime error:" <<< "$out" | head -40
        FAILED=$((FAILED + 1))
    fi
}

for san in address undefined thread; do
    echo ""
    echo "=== $san ==="
    dir="$PROJECT_DIR/build/sanitizer-$san"
    log="$dir/build.log"
    mkdir -p "$dir"
    if ! { cmake -S "$PROJECT_DIR" -B "$dir" -DCMAKE_BUILD_TYPE=Release -DSICE_SANITIZE="$san" \
               -DSICE_ARCH=generic && cmake --build "$dir" --target sice --parallel "$JOBS"; } > "$log" 2>&1; then
        echo "  FAIL: build with $san sanitizer"
        tail -15 "$log"
        FAILED=$((FAILED + 1))
        continue
    fi
    SAN_ENGINE="$dir/sice"
    run_case "search"              "bestmove" "position startpos" "go depth 8" isready
    run_case "invalid FEN"         "error: invalid FEN" "position fen invalid" isready
    run_case "FEN of 10000 chars"  "error: invalid FEN" "position fen $(printf 'r%.0s' {1..10000})" isready
    run_case "perft 3"             "Nodes: 8902" "position startpos" "perft 3"
    run_case "search, 4 threads"   "bestmove" "setoption name Threads value 4" "position startpos" "go depth 9" isready
done

echo ""
echo "Passed: $PASSED, failed: $FAILED"
[ $FAILED -eq 0 ]
