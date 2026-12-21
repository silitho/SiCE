#!/bin/bash
# Runner für alle Zugannotierung Tests (EXT-25)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export SICE_PROJECT_DIR="$PROJECT_DIR" SICE_ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
ANNOTATE_DIR="$PROJECT_DIR/tests/features/annotate"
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
echo "  Zugannotierung Tests (EXT-25)"
echo "============================================"
echo ""

# Liste aller Annotate-Testskripte
ANNOTATE_TESTS=(
    "test_ext_25_basic.sh"
)

for test_file in "${ANNOTATE_TESTS[@]}"; do
    test_path="$ANNOTATE_DIR/$test_file"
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
echo "  Zugannotierung Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-25 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-25 Tests fehlgeschlagen"
    exit 1
fi
