#!/bin/bash
# SiCE - Alle Bewertungs-Tests (EVL-01 bis EVL-07)
# SPEC: §9

cd "$(dirname "$0")"

echo "========================================"
echo "SiCE - Bewertungs-Tests (ME-24)"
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

# EVL-01: Tapered Eval
echo "📊 EVL-01: Tapered Eval (Mg/Eg gemischt nach Phase)"
run_test "test_evl_01_tapered.sh" "EVL-01: Tapered Eval"

# EVL-02: Alle Terme in Version 1
echo "📊 EVL-02: Alle Bewertungsterms"
run_test "test_evl_02_terms.sh" "EVL-02: Alle Terme"

# EVL-03: Rodent-Standardwerte
echo "📊 EVL-03: Rodent-Standardwerte"
run_test "test_evl_03_rodent.sh" "EVL-03: Rodent-Werte"

# EVL-04: Symmetrie
echo "📊 EVL-04: Symmetrie"
run_test "test_evl_04_symmetry.sh" "EVL-04: Symmetrie"

# EVL-05: Pawn Hash & Eval Cache
echo "📊 EVL-05: Pawn Hash Table & Eval Cache"
echo "   ℹ️  Indirekt durch bench-Test abgedeckt (NFR-02)"
echo ""

# EVL-06: Syzygy WDL ersetzt Bewertung
echo "📊 EVL-06: Syzygy WDL ersetzt Bewertung"
run_test "test_evl_06_wdl.sh" "EVL-06: Syzygy WDL"

# EVL-07: Tunbare Parameter
echo "📊 EVL-07: Tunbare Eval-Parameter"
run_test "test_evl_07_tunable.sh" "EVL-07: Tunbare Parameter"

echo ""
echo "========================================"
echo "ME-24 Bewertungs-Tests - Zusammenfassung"
echo "========================================"
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE AKTIVIERTEN BEWERTUNGS-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
