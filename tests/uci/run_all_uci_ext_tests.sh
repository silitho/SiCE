#!/bin/bash
# SiCE - UCI-Erweiterungen Tests
# Haupt-Runner für MultiPV, Ponder und andere Erweiterungen

cd "$(dirname "$0")"

echo "========================================"
echo "SiCE - UCI-Erweiterungen Tests"
echo "========================================"
echo ""

TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

run_test() {
    local test_file="$1"
    local test_name="$2"
    
    if [ ! -f "$test_file" ]; then
        echo "⚠️  $test_name - Skript nicht gefunden ($test_file)"
        return
    fi
    
    echo "📊 $test_name"
    if bash "$test_file" 2>&1; then
        ((PASSED_TESTS++))
    else
        ((FAILED_TESTS++))
    fi
    echo ""
}

run_test "test_multipv_ponder.sh" "MultiPV & Ponder Tests"

echo ""
echo "========================================"
echo "UCI-Erweiterungen - Zusammenfassung"
echo "========================================"
echo "Gesamt: $((PASSED_TESTS + FAILED_TESTS)) Tests"
echo "Bestanden: $PASSED_TESTS"
echo "Fehlgeschlagen: $FAILED_TESTS"
echo ""

if [ $FAILED_TESTS -eq 0 ] && [ $PASSED_TESTS -gt 0 ]; then
    echo "✅ ALLE UCI-ERWEITERUNGEN TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_TESTS -gt 0 ]; then
    echo "❌ $FAILED_TESTS TESTS FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
