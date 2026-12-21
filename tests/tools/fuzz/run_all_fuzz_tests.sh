#!/bin/bash
# SiCE - Fuzz Testing Runner
# Führt alle Fuzz-Tests aus

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"

echo "=========================================="
echo "SiCE - Fuzz Testing Runner"
echo "=========================================="
echo ""

TOTAL=0
PASSED=0
FAILED=0

run_test() {
    local test_name="$1"
    local test_script="$2"
    local test_args="$3"
    
    TOTAL=$((TOTAL + 1))
    
    echo "--- $test_name ---"
    
    if [ ! -f "$test_script" ]; then
        echo "⚠️  Skript nicht gefunden: $test_script"
        echo ""
        return
    fi
    
    if bash "$test_script" $test_args 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
    echo ""
}

# Fuzz-Test mit 1.000 Befehlen (schneller Test)
run_test "Fuzz Test (1.000 commands)" "$PROJECT_DIR/tests/tools/fuzz/fuzz_test.sh" "1000"

# Fuzz-Test mit 5.000 Befehlen (mittlerer Test)
run_test "Fuzz Test (5.000 commands)" "$PROJECT_DIR/tests/tools/fuzz/fuzz_test.sh" "5000"

# Vollständiger Fuzz-Test mit 10.000 Befehlen (SPEC ERR-07)
# Wird nur auf Anfrage ausgeführt, da es länger dauert
# run_test "Fuzz Test (10.000 commands, ERR-07)" "$PROJECT_DIR/tests/tools/fuzz/fuzz_test.sh" "10000"

echo ""
echo "=========================================="
echo "Zusammenfassung"
echo "=========================================="
echo "Tests: $TOTAL"
echo "Bestanden: $PASSED"
echo "Fehlgeschlagen: $FAILED"

if [ $FAILED -eq 0 ] && [ $PASSED -gt 0 ]; then
    echo ""
    echo "✅ ALLE FUZZ-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED -gt 0 ]; then
    echo ""
    echo "❌ $FAILED TEST(S) FEHLGESCHLAGEN"
    exit 1
else
    echo ""
    echo "⚠️  KEINE TESTS AKTIVIERT"
    exit 0
fi
