#!/bin/bash
# SiCE - Draw Recognition Tests Runner
# Führt alle Remiserkennungstests (DRW-01 bis DRW-05) aus

cd "$(dirname "$0")"

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"

echo "=========================================="
echo "SiCE - Remiserkennungstests (DRW-01 bis DRW-05)"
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

# DRW-01: Dreifache Wiederholung
run_test "test_drw_01_repetition.sh" "DRW-01: Dreifache Wiederholung" "DRW-01"

# DRW-02: 50-Züge-Regel
run_test "test_drw_02_fifty_move.sh" "DRW-02: 50-Züge-Regel" "DRW-02"

# DRW-03: Ungenügendes Material
run_test "test_drw_03_insufficient_mat.sh" "DRW-03: Ungenügendes Material" "DRW-03"

# DRW-04: Patt
run_test "test_drw_04_stalemate.sh" "DRW-04: Patt" "DRW-04"

# DRW-05: Contempt-Wirkung
run_test "test_drw_05_contempt.sh" "DRW-05: Contempt-Wirkung" "DRW-05"

echo ""
echo "=========================================="
echo "Remiserkennungstests - Zusammenfassung"
echo "=========================================="
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE REMIS-ERKENNUNGSTESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
