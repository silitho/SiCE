#!/bin/bash
# SiCE - Status Check Script
# Prüft den aktuellen Stand des Projekts und der Tests

echo "=========================================="
echo "SiCE - Project & Test Status"
echo "=========================================="
echo ""

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

# Projekt-Status
echo "📁 PROJECT STATUS:"
echo "------------------"

# Engine binary
if [ -f "$PROJECT_DIR/build/sice" ]; then
    BUILD_TIME=$(stat -f "%m" "$PROJECT_DIR/build/sice" 2>/dev/null || stat -c "%Y" "$PROJECT_DIR/build/sice" 2>/dev/null)
    echo "✅ Engine binary: build/sice (modified: $BUILD_TIME)"
else
    echo "❌ Engine binary: NOT FOUND"
fi

# chess-library
if [ -d "$PROJECT_DIR/include/chess-library" ]; then
    echo "✅ chess-library: vendored"
else
    echo "❌ chess-library: NOT FOUND (waiting for ME-7)"
fi

# Fathom
if [ -d "$PROJECT_DIR/external/fathom" ] && [ "$(ls -A "$PROJECT_DIR/external/fathom" 2>/dev/null)" != "" ]; then
    echo "✅ Fathom: installed"
else
    echo "❌ Fathom: NOT FOUND (waiting for ME-7)"
fi

# Source files
SRC_COUNT=$(find "$PROJECT_DIR/src" -name "*.cpp" -o -name "*.h" 2>/dev/null | wc -l)
if [ $SRC_COUNT -gt 0 ]; then
    echo "✅ Source files: $SRC_COUNT in src/"
else
    echo "❌ Source files: NONE (waiting for ME-7, ME-8, ME-9)"
fi

# CMakeLists.txt
if [ -f "$PROJECT_DIR/CMakeLists.txt" ]; then
    echo "✅ CMakeLists.txt: exists"
else
    echo "❌ CMakeLists.txt: MISSING"
fi

# SPEC.md
if [ -f "$PROJECT_DIR/docs/SPEC.md" ]; then
    echo "✅ SPEC.md: exists (Version 1.0)"
else
    echo "❌ SPEC.md: MISSING"
fi

echo ""
echo "🧪 TEST STATUS:"
echo "---------------"

# Test files
TEST_SCRIPTS=$(find "$PROJECT_DIR/tests" -name "*.sh" 2>/dev/null | wc -l)
TEST_DATA=$(find "$PROJECT_DIR/tests/data" -name "*.epd" -o -name "*.txt" 2>/dev/null | wc -l)

echo "✅ Test scripts: $TEST_SCRIPTS in tests/"
echo "✅ Test data files: $TEST_DATA in tests/data/"
echo "✅ Test README: $(test -f "$PROJECT_DIR/tests/README.md" && echo "exists" || echo "missing")"

echo ""
echo "📋 LINEAR ISSUES:"
echo "----------------"

# Count issues
ALL_ISSUES=$(curl -s "https://api.linear.app/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{issues(filter: {project: {id: \"43de1578-94ee-4ed4-a05a-1b5ff379ff1c\"}}) {totalCount}}"}' 2>/dev/null | grep -oP '"totalCount": \K[0-9]+' || echo "?")

echo "📋 Linear Issues: $ALL_ISSUES"
echo ""

# Test readiness
echo "⚡ TEST READINESS:"
echo "----------------"

if [ -f "$PROJECT_DIR/build/sice" ]; then
    echo "Testing UCI..."
    UCI_OUTPUT=$(echo "uci" | timeout 3 "$PROJECT_DIR/build/sice" 2>&1)
    if echo "$UCI_OUTPUT" | grep -q "uciok"; then
        echo "✅ UCI is working - Ready for basic tests!"
        echo ""
        echo "Try running:"
        echo "  ./tests/run_tests.sh"
    else
        echo "❌ UCI not responding correctly"
        echo "   Output: $UCI_OUTPUT"
    fi
else
    echo "❌ Not ready for tests"
    echo "   Waiting for: build/sice binary"
    echo "   Blocked by: ME-7 (Setup)"
fi

echo ""
echo "=========================================="
echo "NEXT STEPS:"
echo "=========================================="
echo "1. Warten auf ME-7 (Setup mit chess-library und Fathom)"
echo "2. Sobald ME-7 fertig: Erstes Build testen"
echo "3. UCI-Tests ausführen (tests/uci/test_uci_basic.sh)"
echo "4. Perft-Tests ausführen (tests/perft/test_perft.sh)"
echo ""
echo "Linear Issues: See project for details"
echo "=========================================="
