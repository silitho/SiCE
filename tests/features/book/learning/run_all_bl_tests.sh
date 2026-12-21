#!/bin/bash
# Runner für alle Buch-Lernen Tests (EXT-43)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
BL_DIR="$PROJECT_DIR/tests/features/book/learning"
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
echo "  Buch-Lernen Tests (EXT-43)"
echo "============================================"
echo ""

# Liste aller Book Learning-Testskripte
BL_TESTS=(
    "test_ext_43_basic.sh"
)

for test_file in "${BL_TESTS[@]}"; do
    test_path="$BL_DIR/$test_file"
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
        echo "⚠️  WARNING: Testskript nicht gefunden: $test_path"
        echo ""
    fi
done

# Zusammenfassung
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo "============================================"
echo "  Buch-Lernen Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-43 Tests bestanrden!"
    exit 0
else
    echo "❌ Einige EXT-43 Tests fehlgeschlagen"
    exit 1
fi
