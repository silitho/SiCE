#!/bin/bash
# Runner für alle ERR-Tests (ERR-01 bis ERR-07)
# Dieser Script führt alle Fehlerbehandlungs-Tests aus

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export SICE_PROJECT_DIR="$PROJECT_DIR" SICE_ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
CLI_DIR="$PROJECT_DIR/tests/core/cli"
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
echo "  ERR-Tests (Fehlerbehandlung)"
echo "============================================"
echo ""

# Liste aller ERR-Testskripte
ERR_TESTS=(
    "test_err_01_unknown_command.sh"
    "test_err_02_illegal_move.sh"
    "test_err_03_invalid_fen.sh"
    "test_err_04_invalid_option.sh"
    "test_err_05_invalid_position.sh"
    "test_err_06_invalid_go.sh"
    "test_err_07_no_position.sh"
)

# ERR-Tests ausführen
for test_file in "${ERR_TESTS[@]}"; do
    test_path="$CLI_DIR/$test_file"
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
echo "  ERR-Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-Tests bestanden!"
    exit 0
else
    echo "❌ Einige ERR-Tests fehlgeschlagen"
    exit 1
fi
