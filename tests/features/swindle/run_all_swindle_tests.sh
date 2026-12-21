#!/bin/bash
# Runner für alle Swindle-Modus Tests (EXT-50)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export SICE_PROJECT_DIR="$PROJECT_DIR" SICE_ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
SWINDLE_DIR="$PROJECT_DIR/tests/features/swindle"
PASS=0
FAIL=0
TOTAL=0
START_TIME=$(date +%s)

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

echo "============================================"
echo "  Swindle-Modus Tests (EXT-50)"
echo "============================================"
echo ""

# Liste aller Swindle-Testskripte
SWINDLE_TESTS=(
    "test_ext_50_basic.sh"
)

for test_file in "${SWINDLE_TESTS[@]}"; do
    test_path="$SWINDLE_DIR/$test_file"
    test_name=$(basename "$test_file" .sh)
    
    if [ -f "$test_path" ]; then
        echo "--- $test_name ---"
        
        if bash "$test_path"; then
            pass "$test_name"
        else
            fail "$test_name"
        fi
        
        TOTAL=$((TOTAL + 1))
        echo ""
    else
        fail "Testskript nicht gefunden: $test_path"
        TOTAL=$((TOTAL + 1))
        echo ""
    fi
done

# Zusammenfassung
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo "============================================"
echo "  Swindle-Modus Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-50 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-50 Tests fehlgeschlagen"
    exit 1
fi
