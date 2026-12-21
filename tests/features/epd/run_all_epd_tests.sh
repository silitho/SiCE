#!/bin/bash
# SiCE - EPD Tests Runner
# Führt alle EPD-Tests (EXT-21) aus

cd "$(dirname "$0")"

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"

echo "=========================================="
echo "SiCE - EPD-Tests (EXT-21)"
echo "=========================================="
echo ""

TOTAL_SCRIPTS=0
PASSED_SCRIPTS=0
FAILED_SCRIPTS=0

run_test() {
    local test_file="$1"
    local test_name="$2"
    local spec_id="$3"
    
    if [ ! -f "$test_file" ]; then
        echo "⚠️  $test_name - Skript nicht gefunden ($test_file)"
        echo ""
        return
    fi
    
    echo "--- $test_name ($spec_id) ---"
    if bash "$test_file" 2>&1; then
        ((PASSED_SCRIPTS++))
    else
        ((FAILED_SCRIPTS++))
    fi
    TOTAL_SCRIPTS=$((TOTAL_SCRIPTS + 1))
    echo ""
}

# EXT-21: EPD-Testsuiten
run_test "test_ext21_epd_basic.sh" "EXT-21: EPD Grundfunktionalität" "EXT-21"
run_test "test_ext21_epd_wac.sh" "EXT-21: EPD mit WAC-Suite" "EXT-21, NFR-04"
run_test "test_ext21_epd_arguments.sh" "EXT-21: EPD Kommandozeilenargumente" "EXT-21, ARG-09"

echo ""
echo "=========================================="
echo "EPD Tests - Zusammenfassung"
echo "=========================================="
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE EPD-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
