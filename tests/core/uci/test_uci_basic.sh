#!/bin/bash
# SiCE - UCI Basic Tests
# Testet grundlegende UCI-Protokoll-Funktionalität
# SPEC IDs: UCI-01, UCI-02, UCI-10, MOD-02

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=5
PASSED=0
FAILED=0
TOTAL=0

function test_case() {
    local name="$1"
    local input="$2"
    local expected="$3"
    local spec_id="$4"
    
    TOTAL=$((TOTAL + 1))
    
    if [ ! -f "$ENGINE" ]; then
        echo "⚠️  Engine not found: $ENGINE"
        echo "   Skipping test: $name ($spec_id)"
        return
    fi
    
    # Run engine with input and capture output
    output=$(echo -e "$input" | timeout $TIMEOUT "$ENGINE" 2>&1)
    
    # Check if expected string is in output
    if echo "$output" | grep -q "$expected"; then
        echo "✅ PASS: $name ($spec_id)"
        PASSED=$((PASSED + 1))
    else
        echo "❌ FAIL: $name ($spec_id)"
        echo "   Input:    $input"
        echo "   Expected: $expected"
        echo "   Got:      $output"
        FAILED=$((FAILED + 1))
    fi
}

echo "========================================"
echo "SiCE - UCI Basic Tests"
echo "========================================"
echo ""

# Test: uci command (UCI-01, MOD-02)
test_case "uci command response" "uci" "uciok" "UCI-01, MOD-02"

# Test: isready command (UCI-02)
test_case "isready command" "uci\nisready" "readyok" "UCI-02"

# Test: ucinewgame (UCI-03)
test_case "ucinewgame command" "uci\nucinewgame\nisready" "readyok" "UCI-03"

# Test: id name in uci response
test_case "id name present" "uci" "id name SiCE" "UCI-01"

# Test: id author in uci response
test_case "id author present" "uci" "id author" "UCI-01"

# Test: case-insensitive setoption (UCI-10)
test_case "case-insensitive option" "uci\nsetoption name hash value 32\nsetoption name HASH value 64\nisready" "readyok" "UCI-10"

# Test: quit command (MOD-06)
echo -e "quit" | timeout 2 "$ENGINE" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "✅ PASS: quit command exits cleanly (MOD-06)"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: quit command does not exit cleanly (MOD-06)"
    FAILED=$((FAILED + 1))
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "========================================"
echo "Results: $PASSED/$TOTAL passed, $FAILED failed"
echo "========================================"

if [ $FAILED -gt 0 ]; then
    exit 1
fi
exit 0
