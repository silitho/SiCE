#!/bin/bash
# 
# SiCE - EXT-27 Test: Syzygy-Steuerung
# SPEC: EXT-27
# Beschreibung: SyzygyProbeLimit, SyzygyProbeDepth, Syzygy50MoveRule Optionen
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Gehe zwei Ebenen hoch, um zum Projekt-Root zu gelangen
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Suchpfade für sice-Binärdatei
SICE_PATHS=(
    "${PROJECT_ROOT}/sice"
    "${PROJECT_ROOT}/build/sice"
    "${PROJECT_ROOT}/build/Release/sice"
)

# Finde die erste existierende sice-Binärdatei
SICE_BIN=""
for path in "${SICE_PATHS[@]}"; do
    if [ -f "$path" ]; then
        SICE_BIN="$path"
        break
    fi
done

# Test-Name und SPEC-ID
TEST_NAME="EXT-27: Syzygy-Steuerung"
SPEC_ID="EXT-27"

# Farbcodes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Ergebnisse
PASS_COUNT=0
FAIL_COUNT=0
TOTAL_TESTS=0

# Function to run engine with commands
run_engine() {
    local input="$1"
    echo -e "$input" | "$SICE_BIN" 2>&1
}

# Function to check if string exists in output
check_output() {
    local output="$1"
    local pattern="$2"
    local description="$3"
    if echo "$output" | grep -q "$pattern"; then
        echo -e "${GREEN}✓ PASS${NC}: $description"
        ((PASS_COUNT++))
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}: $description"
        echo -e "  Expected pattern: $pattern"
        echo -e "  Output:\n$output"
        ((FAIL_COUNT++))
        return 1
    fi
}

echo "=============================================="
echo "SiCE Test: $TEST_NAME"
echo "SPEC ID: $SPEC_ID"
echo "=============================================="
echo ""

# Check if sice binary exists
if [ -z "$SICE_BIN" ] || [ ! -f "$SICE_BIN" ]; then
    echo -e "${RED}ERROR${NC}: SiCE binary not found"
    echo "Searched paths:"
    for path in "${SICE_PATHS[@]}"; do
        echo "  - $path"
    done
    exit 1
fi

# Test 1: Check SyzygyProbeLimit option exists in uci output
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo "Test 1: SyzygyProbeLimit option exists..."

output=$(run_engine "uci")

check_output "$output" "SyzygyProbeLimit" \
    "SyzygyProbeLimit option is listed in UCI output"

# Test 2: Check SyzygyProbeDepth option exists in uci output
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 2: SyzygyProbeDepth option exists..."

check_output "$output" "SyzygyProbeDepth" \
    "SyzygyProbeDepth option is listed in UCI output"

# Test 3: Check Syzygy50MoveRule option exists in uci output
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 3: Syzygy50MoveRule option exists..."

check_output "$output" "Syzygy50MoveRule" \
    "Syzygy50MoveRule option is listed in UCI output"

# Test 4: Set SyzygyProbeLimit to valid value
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 4: Set SyzygyProbeLimit to 5..."

output=$(run_engine "uci\nsetoption name SyzygyProbeLimit value 5\nisready\nquit")

check_output "$output" "readyok" \
    "Engine accepts SyzygyProbeLimit = 5"

# Test 5: Set SyzygyProbeDepth to valid value
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 5: Set SyzygyProbeDepth to 3..."

output=$(run_engine "uci\nsetoption name SyzygyProbeDepth value 3\nisready\nquit")

check_output "$output" "readyok" \
    "Engine accepts SyzygyProbeDepth = 3"

# Test 6: Set Syzygy50MoveRule to false
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 6: Set Syzygy50MoveRule to false..."

output=$(run_engine "uci\nsetoption name Syzygy50MoveRule value false\nisready\nquit")

check_output "$output" "readyok" \
    "Engine accepts Syzygy50MoveRule = false"

# Test 7: Set Syzygy50MoveRule to true
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 7: Set Syzygy50MoveRule to true..."

output=$(run_engine "uci\nsetoption name Syzygy50MoveRule value true\nisready\nquit")

check_output "$output" "readyok" \
    "Engine accepts Syzygy50MoveRule = true"

# Test 8: Verify SyzygyProbeLimit range (1-7)
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 8: SyzygyProbeLimit range check..."

output=$(run_engine "uci")

check_output "$output" "SyzygyProbeLimit.*min 0 max 7" \
    "SyzygyProbeLimit has correct range (0-7)"

# Test 9: Verify SyzygyProbeDepth range (1-100)
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 9: SyzygyProbeDepth range check..."

check_output "$output" "SyzygyProbeDepth.*1.*100" \
    "SyzygyProbeDepth has correct range (1-100)"

# Summary
echo ""
echo "=============================================="
echo "Test Summary: $TEST_NAME"
echo "=============================================="
echo "Total Tests: $TOTAL_TESTS"
echo -e "${GREEN}Passed: $PASS_COUNT${NC}"
echo -e "${RED}Failed: $FAIL_COUNT${NC}"
echo "=============================================="

# Exit with appropriate code
if [ $FAIL_COUNT -eq 0 ]; then
    echo -e "${GREEN}✅ ALL TESTS PASSED${NC}"
    exit 0
else
    echo -e "${RED}❌ SOME TESTS FAILED${NC}"
    exit 1
fi
