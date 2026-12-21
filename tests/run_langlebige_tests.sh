#!/bin/bash
# SiCE - Langlebige Tests Runner (Performance + Timing)
# Führt alle Langläufer-Tests aus, die zu lange für den Haupt-Test-Runner dauern
# Ausführung: ./tests/run_langlebige_tests.sh

echo "=============================================="
echo "SiCE - Langlebige Tests (Performance + Timing)"
echo "=============================================="
echo ""
echo "Hinweis: Diese Tests dauern mehrere Minuten pro Test"
echo "Sie wurden aus dem Haupt-Test-Runner entfernt, um automatisierte Läufe zu beschleunigen."
echo ""

# Performance-Tests
if [ -f "./tests/performance/run_performance_tests.sh" ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "PERFORMANCE TESTS"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    if bash ./tests/performance/run_performance_tests.sh; then
        echo "✅ Performance-Tests: PASSED"
    else
        echo "❌ Performance-Tests: FAILED"
    fi
    echo ""
fi

# Timing-Tests
if [ -f "./tests/timing/run_all_timing_tests.sh" ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "TIMING TESTS"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    if bash ./tests/timing/run_all_timing_tests.sh; then
        echo "✅ Timing-Tests: PASSED"
    else
        echo "❌ Timing-Tests: FAILED"
    fi
    echo ""
else
    echo "⚠️  Timing-Tests: Skript nicht gefunden (./tests/timing/run_all_timing_tests.sh)"
    echo ""
fi

echo "=============================================="
echo "Langlebige Tests - Zusammenfassung"
echo "=============================================="
echo "Performance-Tests und Timing-Tests wurden getrennt ausgeführt."
echo "Prüfen Sie die einzelnen Ausgaben oben für Details."
