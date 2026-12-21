#!/bin/bash
# SiCE - UCI-15 Test: Unbekannte Befehle
# SPEC UCI-15: Unbekannte Befehle MÜSSEN ignoriert werden; 
# SiCE gibt dazu `info string unknown command: <Zeile>` aus und läuft weiter.
#
# Test: Nach einem unbekannten Befehl folgt auf `isready` ein `readyok`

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
        echo "⚠️  [SKIP] $name ($spec_id) - Engine not found"
        return
    fi
    
    echo "🔍 Testing: $name ($spec_id)"
    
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
    echo ""
}

echo "=========================================="
echo "SiCE - UCI-15 Test (Unknown Commands)"
echo "=========================================="
echo ""

# Test 1: Unbekannter Befehl "foo" gibt unknown command aus
test_case \
    "unknown command 'foo'" \
    "uci\nfoo\n" \
    "info string unknown command: foo" \
    "UCI-15"

# Test 2: Nach unbekanntem Befehl läuft Engine weiter (isready → readyok)
output=$(echo -e "uci\nfoo\nisready" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output" | grep -q "readyok"; then
    echo "✅ PASS: Engine continues after unknown command (UCI-15)"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: Engine does not continue after unknown command (UCI-15)"
    echo "   Output: $output"
    FAILED=$((FAILED + 1))
fi
TOTAL=$((TOTAL + 1))

# Test 3: Unbekannter Befehl mit Leerzeichen
test_case \
    "unknown command with spaces" \
    "uci\nbar baz qux\n" \
    "info string unknown command: bar baz qux" \
    "UCI-15"

# Test 4: Mehrere unbekannte Befehle
test_case \
    "multiple unknown commands" \
    "uci\nfoo\nbar\nbaz\n" \
    "info string unknown command: foo" \
    "UCI-15"

echo ""
echo "=========================================="
echo "Results: $PASSED/$TOTAL passed, $FAILED failed"
echo "=========================================="

if [ $FAILED -gt 0 ]; then
    exit 1
fi
exit 0
