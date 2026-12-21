#!/bin/bash
# Runner für alle Monte-Carlo-Tests (EXT-54)
# Dieser Script führt alle Monte-Carlo-Tests aus

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export SICE_PROJECT_DIR="$PROJECT_DIR" SICE_ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
MC_DIR="$PROJECT_DIR/tests/features/montecarlo"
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
echo "  Monte-Carlo Tests (EXT-54)"
echo "============================================"
echo ""

# Liste aller Monte-Carlo-Testskripte
MC_TESTS=(
    "test_mc_01_basic.sh"
)

# Monte-Carlo-Tests ausführen
for test_file in "${MC_TESTS[@]}"; do
    test_path="$MC_DIR/$test_file"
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
        fail "Testskript nicht gefunden: $test_path"
        TOTAL=$((TOTAL + 1))
        echo ""
    fi
done

# Zusammenfassung
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo "============================================"
echo "  Monte-Carlo Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle Monte-Carlo Tests bestanden!"
    exit 0
else
    echo "❌ Einige Monte-Carlo Tests fehlgeschlagen"
    exit 1
fi
