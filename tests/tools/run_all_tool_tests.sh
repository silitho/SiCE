#!/bin/bash
# SiCE - Tools Tests Runner
# Führt alle Werkzeugtests (TOOL-01 bis TOOL-03, ARG-09) aus

cd "$(dirname "$0")"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

echo "=========================================="
echo "SiCE - Werkzeugtests (TOOL-01 bis TOOL-03, ARG-09)"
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

# TOOL-01: bench
run_test "test_tool_01_bench.sh" "TOOL-01: bench" "TOOL-01, BLD-05"

# TOOL-02: perft und divide
run_test "test_tool_02_perft.sh" "TOOL-02: perft/divide" "TOOL-02, NFR-01"

# TOOL-03: eval
run_test "test_tool_03_eval.sh" "TOOL-03: eval" "TOOL-03, EVL-01, EVL-02"

# ARG-09: sice bench/perft/eval/divide
run_test "test_arg_09_commands.sh" "ARG-09: sice Befehle" "ARG-09"

echo ""
echo "=========================================="
echo "Werkzeugtests - Zusammenfassung"
echo "=========================================="
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE WERKZEUGTESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
