#!/bin/bash
# SiCE - Long-running Tests Runner (Performance + Timing)
# Executes all long-running tests that take too long for the main test runner
# Usage: ./tests/run_longrunning_tests.sh

echo "=============================================="
echo "SiCE - Long-running Tests (Performance + Timing)"
echo "=============================================="
echo ""
echo "Note: These tests take several minutes per test"
echo "They have been removed from the main test runner to speed up automated runs."
echo ""

# Set working directory
CDIR="$(cd "$(dirname "$0")" && pwd)"
cd "$CDIR"

# Performance-Tests
if [ -f "performance/run_performance_tests.sh" ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "PERFORMANCE TESTS"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    if bash performance/run_performance_tests.sh; then
        echo "✅ Performance-Tests: PASSED"
    else
        echo "❌ Performance-Tests: FAILED"
    fi
    echo ""
else
    echo "⚠️  Performance-Tests: Script not found (performance/run_performance_tests.sh)"
    echo ""
fi

# Timing-Tests
if [ -f "core/timing/run_all_timing_tests.sh" ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "TIMING TESTS"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    if bash core/timing/run_all_timing_tests.sh; then
        echo "✅ Timing-Tests: PASSED"
    else
        echo "❌ Timing-Tests: FAILED"
    fi
    echo ""
else
    echo "⚠️  Timing-Tests: Script not found (core/timing/run_all_timing_tests.sh)"
    echo ""
fi

echo "=============================================="
echo "Long-running Tests - Summary"
echo "=============================================="
echo "Performance tests and timing tests were executed separately."
echo "Check the individual outputs above for details."
