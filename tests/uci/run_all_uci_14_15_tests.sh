#!/bin/bash
# SiCE - UCI-14 und UCI-15 Tests
# Runner für die neuen SPEC-Tests

cd "$(dirname "$0")"

echo "=========================================="
echo "SiCE - UCI-14 und UCI-15 Tests"
echo "=========================================="
echo ""

TOTAL=0
PASSED=0
FAILED=0

run_test() {
    local test_file="$1"
    local test_name="$2"
    local spec_id="$3"
    
    TOTAL=$((TOTAL + 1))
    
    if [ ! -f "$test_file" ]; then
        echo "⚠️  $test_name ($spec_id) - Skript nicht gefunden"
        echo ""
        return
    fi
    
    echo "--- $test_name ($spec_id) ---"
    if bash "$test_file" 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
    echo ""
}

# UCI-14: info currmove Ausgabe
run_test "test_uci_14_currmove.sh" "UCI-14: currmove Ausgabe" "UCI-14"

# UCI-15: Unbekannte Befehle
run_test "test_uci_15_unknown.sh" "UCI-15: Unbekannte Befehle" "UCI-15"

echo ""
echo "=========================================="
echo "Zusammenfassung"
echo "=========================================="
echo "Tests: $TOTAL"
echo "Bestanden: $PASSED"
echo "Fehlgeschlagen: $FAILED"

if [ $FAILED -eq 0 ] && [ $PASSED -gt 0 ]; then
    echo ""
    echo "✅ ALLE UCI-14/15 TESTS BESTANDEN!"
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
