#!/bin/bash
# SiCE - Chess960 Tests Runner
# Führt alle Chess960-Tests (C960-01 bis C960-03) aus

cd "$(dirname "$0")"

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"

echo "=========================================="
echo "SiCE - Chess960 Tests (C960-01 bis C960-03)"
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

# C960-01: X-FEN und Shredder-FEN
run_test "test_c960_01_fen_format.sh" "C960-01: FEN-Formate" "C960-01"

# C960-02: Rochade-Notation
run_test "test_c960_02_rochade_notation.sh" "C960-02: Rochade-Notation" "C960-02"

# C960-03: Perft im Chess960-Modus
run_test "test_c960_03_perft.sh" "C960-03: Perft" "C960-03"

# BOK-07: Buch im Chess960-Modus deaktiviert
run_test "test_c960_book_disabled.sh" "BOK-07: Buch deaktiviert" "BOK-07"

echo ""
echo "=========================================="
echo "Chess960 Tests - Zusammenfassung"
echo "=========================================="
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE CHESS960-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
