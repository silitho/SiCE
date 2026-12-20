#!/bin/bash
# SiCE - Alle Such-Tests (SRC-01 bis SRC-09)
# SPEC: §7

cd "$(dirname "$0")"

echo "========================================"
echo "SiCE - Such-Tests (ME-24)"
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

# SRC-01: PVS + Iterative Deepening + Quiescence + TT
echo "📊 SRC-01: PVS + ID + Quiescence + TT"
run_test "test_src_01_pvs.sh" "SRC-01: PVS"

# SRC-02: Suchtechniken (NMP, LMR, Futility, Razoring, LMP, MD, Check Ext, SEE)
echo "📊 SRC-02: Suchtechniken"
run_test "test_src_02_techniques.sh" "SRC-02: Suchtechniken"

# SRC-03: Zugsortierung (TT, MVV-LVA, Killer, Counter, History, schlechte Schläge)
echo "📊 SRC-03: Zugsortierung"
run_test "test_src_03_move_ordering.sh" "SRC-03: Zugsortierung"

# SRC-04: Aspiration Windows (bereits vorhanden)
echo "📊 SRC-04: Aspiration Windows"
run_test "test_src_04_aspiration.sh" "SRC-04: Aspiration Windows"

# SRC-05: Mattwerte (bereits vorhanden)
echo "📊 SRC-05: Mattwerte"
run_test "test_src_05_mate_values.sh" "SRC-05: Mattwerte"

# SRC-06: Determinismus (wird durch Performance-Tests abgedeckt)
echo "📊 SRC-06: Determinismus"
echo "   ℹ️  Wird durch Performance-Tests (test_src06_determinism.sh) abgedeckt"
echo ""

# SRC-07: Lazy SMP (wird durch Performance-Tests abgedeckt)
echo "📊 SRC-07: Lazy SMP"
echo "   ℹ️  Wird durch Performance-Tests (test_ext03_smp.sh) abgedeckt"
echo ""

# SRC-08: Syzygy DTZ nur an der Wurzel, WDL in Suche
echo "📊 SRC-08 + TB-01-TB-04: Syzygy DTZ/WDL"
run_test "test_src_08_syzygy_dt.sh" "SRC-08: Syzygy DTZ/WDL"

# SRC-09: MultiPV
echo "📊 SRC-09: MultiPV"
run_test "test_src_09_multipv.sh" "SRC-09: MultiPV"

echo ""
echo "========================================"
echo "ME-24 Such-Tests - Zusammenfassung"
echo "========================================"
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE AKTIVIERTEN SUCH-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
