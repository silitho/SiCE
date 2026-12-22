#!/bin/bash
# SiCE - all hash related tests. The tests themselves live in core/cli and features/fingerprint.
# EXT-12 (saved hash table) has no test yet: add tests/validation/hash/test_ext_12*.sh, it runs automatically.
# Exit code: 0 = all passed, 1 = a test failed or is missing.

HASH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$HASH_DIR/../../.." && pwd)}"
export SICE_PROJECT_DIR="$PROJECT_DIR"
export SICE_ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

if [ ! -x "$SICE_ENGINE" ]; then
    echo "❌ Engine nicht gefunden: $SICE_ENGINE"
    echo "   Bitte zuerst bauen: cmake -B build && cmake --build build"
    exit 1
fi
echo "SiCE - Hash-Tests, Engine: $SICE_ENGINE"

TESTS=(
    "$PROJECT_DIR/tests/core/cli/test_arg_03_hash.sh"             # ARG-03
    "$PROJECT_DIR/tests/features/fingerprint/test_ext_52_fingerprint.sh"  # EXT-52
)
EXT12=0
for f in "$HASH_DIR"/test_ext_12*.sh; do
    [ -f "$f" ] && TESTS+=("$f") && EXT12=1
done

PASSED=0
FAILED=0
for test_file in "${TESTS[@]}"; do
    echo ""
    echo "--- $(basename "$test_file") ---"
    if [ -f "$test_file" ] && bash "$test_file" </dev/null; then
        PASSED=$((PASSED + 1))
    else
        [ -f "$test_file" ] || echo "nicht gefunden: $test_file"
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN: $(basename "$test_file")"
    fi
done

echo ""
echo "Bestanden: $PASSED, fehlgeschlagen: $FAILED"
[ $EXT12 -eq 0 ] && echo "⚠️  EXT-12 (gespeicherte Hashtabelle): kein Test vorhanden"
[ $FAILED -eq 0 ]
