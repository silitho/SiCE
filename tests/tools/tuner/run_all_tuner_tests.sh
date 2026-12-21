#!/bin/bash
# Runner für alle Tuner Tests (TUN-01 bis TUN-04)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TUNER_DIR="$PROJECT_DIR/tests/tools/tuner"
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
echo "  Tuner Tests (TUN-01 bis TUN-04)"
echo "============================================"
echo ""

# Liste aller Tuner-Testskripte
TUNER_TESTS=(
    "test_tun_01_basic.sh"
)

for test_file in "${TUNER_TESTS[@]}"; do
    test_path="$TUNER_DIR/$test_file"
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
echo "  Tuner Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle TUN-Tests bestanrden!"
    exit 0
else
    echo "❌ Einige TUN-Tests fehlgeschlagen"
    exit 1
fi
