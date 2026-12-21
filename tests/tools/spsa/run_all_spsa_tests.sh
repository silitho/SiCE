#!/bin/bash
# Runner für alle SPSA-Tests (EXT-22)
# Dieser Script führt alle SPSA-Tests aus

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
SPSA_DIR="$PROJECT_DIR/tests/tools/spsa"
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

# Sicherheitsprüfung: Engine existiert
ENGINE="$PROJECT_DIR/build/sice"
if [ ! -f "$ENGINE" ]; then
    echo "❌ ERROR: Engine nicht gefunden: $ENGINE"
    echo "Bitte zuerst den Build ausführen: cmake -B build && cmake --build build"
    exit 1
fi

echo "============================================"
echo "  SPSA Tests (EXT-22)"
echo "============================================"
echo ""

# Liste aller SPSA-Testskripte
SPSA_TESTS=(
    "test_spsa_01_basic.sh"
)

# SPSA-Tests ausführen
for test_file in "${SPSA_TESTS[@]}"; do
    test_path="$SPSA_DIR/$test_file"
    test_name=$(basename "$test_file" .sh)
    
    if [ -f "$test_path" ]; then
        echo "--- $test_name ---"
        
        # Führe den Test aus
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
echo "  SPSA Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle SPSA Tests bestanrden!"
    exit 0
else
    echo "❌ Einige SPSA Tests fehlgeschlagen"
    exit 1
fi
