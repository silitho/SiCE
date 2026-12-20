#!/bin/bash
# SiCE - Alle Buch-Tests
# Haupt-Runner für BOK-01 bis BOK-08

cd "$(dirname "$0")"

echo "========================================"
echo "SiCE - Buch-Tests (ME-16)"
echo "========================================"
echo ""

TOTAL_SCRIPTS=0
PASSED_SCRIPTS=0
FAILED_SCRIPTS=0

run_test() {
    local test_file="$1"
    local test_name="$2"
    
    if [ ! -f "$test_file" ]; then
        echo "⚠️  $test_name - Skript nicht gefunden ($test_file)"
        echo ""
        return
    fi
    
    echo "--- $test_name ---"
    if bash "$test_file" 2>&1; then
        ((PASSED_SCRIPTS++))
    else
        ((FAILED_SCRIPTS++))
    fi
    TOTAL_SCRIPTS=$((TOTAL_SCRIPTS + 1))
    echo ""
}

# BOK-01 bis BOK-07, BOK-09: Buch-Funktionalität
echo "📚 BOK-01-BOK-07, BOK-09: Buch-Funktionalität"
run_test "test_book_functionality.sh" "BOK: Funktionalität (Optionen, Laden, Filter, BestMove)"

# BOK-08: makebook
echo "📚 BOK-08: makebook"
run_test "test_book_makebook.sh" "BOK-08: makebook aus PGN"

echo ""
echo "========================================"
echo "Buch-Tests - Zusammenfassung"
echo "========================================"
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE BUCH-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
