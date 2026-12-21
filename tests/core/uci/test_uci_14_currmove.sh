#!/bin/bash
# SiCE - UCI-14 Test: info currmove Ausgabe
# SPEC UCI-14: SOLL `info currmove <Zug> currmovenumber <n>` ausgeben, 
# frühestens 1 s nach Suchbeginn.
#
# Test: Nach `go movetime 3000` müssen `currmove`-Zeilen erscheinen

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=10
PASSED=0
FAILED=0
TOTAL=0

function test_case() {
    local name="$1"
    local input="$2"
    local expected_pattern="$3"
    local spec_id="$4"
    local min_time="$5"
    
    TOTAL=$((TOTAL + 1))
    
    if [ ! -f "$ENGINE" ]; then
        echo "⚠️  [SKIP] $name ($spec_id) - Engine not found"
        return
    fi
    
    echo "🔍 Testing: $name ($spec_id)"
    
    # Run engine with input and capture output
    output=$(echo -e "$input" | timeout $TIMEOUT "$ENGINE" 2>&1)
    
    # Check for currmove in output
    if echo "$output" | grep -q "currmove"; then
        echo "✅ PASS: $name ($spec_id)"
        echo "   Found currmove in output"
        PASSED=$((PASSED + 1))
    else
        echo "❌ FAIL: $name ($spec_id)"
        echo "   Expected: currmove output"
        echo "   Got: $output"
        FAILED=$((FAILED + 1))
    fi
    echo ""
}

echo "=========================================="
echo "SiCE - UCI-14 Test (currmove)"
echo "=========================================="
echo ""

# Test 1: currmove erscheint bei langer Suche (movetime 3000)
test_case \
    "currmove appears in long search" \
    "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nposition startpos\ngo movetime 3000" \
    "currmove" \
    "UCI-14" \
    "1000"

# Test 2: currmove hat korrekte Format: currmove <Zug> currmovenumber <n>
output=$(echo -e "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nposition startpos\ngo movetime 3000" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output" | grep -qE "currmove [a-h][1-8][a-h][1-8] currmovenumber [0-9]+"; then
    echo "✅ PASS: currmove format is correct (UCI-14)"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: currmove format is incorrect (UCI-14)"
    echo "   Output: $output"
    FAILED=$((FAILED + 1))
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=========================================="
echo "Results: $PASSED/$TOTAL passed, $FAILED failed"
echo "=========================================="

if [ $FAILED -gt 0 ]; then
    exit 1
fi
exit 0
