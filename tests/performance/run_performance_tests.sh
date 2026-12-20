#!/bin/bash
# SiCE - Performance Tests Runner
# Führt alle Performance-Tests aus

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
PERF_DIR="${SICE_PERF_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"

PASSED=0
FAILED=0
TOTAL=0

echo "=========================================="
echo "SiCE - Performance Tests Runner"
echo "=========================================="
echo ""

# Führe alle Performance-Tests aus
for test in "test_nfr02_nps" "test_nfr04_wac" "test_src06_determinism" "test_nfr06_memory" "test_ext03_smp"; do
    test_file="$PERF_DIR/${test}.sh"
    
    if [ -f "$test_file" ] && [ -x "$test_file" ]; then
        TOTAL=$((TOTAL + 1))
        echo "=========================================="
        echo "Führe aus: $test"
        echo "=========================================="
        
        if bash "$test_file" 2>&1; then
            PASSED=$((PASSED + 1))
            echo ""
        else
            FAILED=$((FAILED + 1))
            echo ""
        fi
    else
        echo "⚠️  Test nicht gefunden oder nicht ausführbar: $test_file"
    fi
done

echo ""
echo "=========================================="
echo "Performance Tests - Zusammenfassung"
echo "=========================================="
echo "Gesamt:   $TOTAL"
echo "Bestanden: $PASSED ✅"
echo "Fehlgeschlagen: $FAILED ❌"
echo "=========================================="

if [ $FAILED -gt 0 ]; then
    exit 1
fi
exit 0
