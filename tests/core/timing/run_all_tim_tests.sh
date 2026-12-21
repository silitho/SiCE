#!/bin/bash
# SiCE - Alle Zeitmanagement-Tests (TIM-01 bis TIM-09)
# SPEC: §6

cd "$(dirname "$0")"

echo "========================================"
echo "SiCE - Zeitmanagement-Tests (ME-23)"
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
        echo ""
        return
    fi
    
    echo "--- $test_name ---"
    if bash "$test_file" 2>&1; then
        ((PASSED_TESTS++))
    else
        ((FAILED_TESTS++))
    fi
    echo ""
}

# TIM-01: go Parameter (depth, nodes, mate, movetime, infinite)
echo "📊 TIM-01: go Parameter"
run_test "test_tim_01_go_parameters.sh" "TIM-01: go Parameter"

# TIM-02: Zeitlimits (weiche/harte)
echo "📊 TIM-02: Zeitlimits (weiche/harte Limits)"
run_test "test_tim_02_time_limits.sh" "TIM-02: Zeitlimits"

# TIM-03: movestogo Skalierung
echo "📊 TIM-03: movestogo Skalierung"
run_test "test_tim_03_movestogo.sh" "TIM-03: movestogo"

# TIM-04: Bestandsstabilität (früheres Ende bei stabiler Variante)
echo "📊 TIM-04: Bestandsstabilität"
run_test "test_tim_04_time_adjustment.sh" "TIM-04: Bestandsstabilität"

# TIM-05: Move Overhead
echo "📊 TIM-05: Move Overhead Abzug"
run_test "test_tim_05_move_overhead.sh" "TIM-05: Move Overhead"

# TIM-06: Einziger legaler Zug
echo "📊 TIM-06: Einziger legaler Zug"
run_test "test_tim_06_single_move.sh" "TIM-06: Einziger Zug"

# TIM-07: Stables Mate
echo "📊 TIM-07: Stables Mate"
run_test "test_tim_07_stable_mate.sh" "TIM-07: Stables Mate"

# TIM-08: ponderhit
echo "📊 TIM-08: ponderhit"
run_test "test_tim_08_ponderhit.sh" "TIM-08: ponderhit"

# TIM-09: Keine Zeitüberschreitung (Langläufer - überspringen)
echo "📊 TIM-09: Keine Zeitüberschreitung"
echo "   ⏳ Langläufer - übersprungen (1000 Partien benötigen Stunden)"
echo ""

echo ""
echo "========================================"
echo "ME-23 Zeitmanagement-Tests - Zusammenfassung"
echo "========================================"
echo "Gesamt: $((PASSED_TESTS + FAILED_TESTS)) Testskripte"
echo "Bestanden: $PASSED_TESTS"
echo "Fehlgeschlagen: $FAILED_TESTS"
echo ""

if [ $FAILED_TESTS -eq 0 ] && [ $PASSED_TESTS -gt 0 ]; then
    echo "✅ ALLE AKTIVIERTEN TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_TESTS -gt 0 ]; then
    echo "❌ $FAILED_TESTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
