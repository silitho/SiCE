#!/bin/bash
# 
# SiCE - EXT-40 Test: Analysemodus
# SPEC: EXT-40
# Beschreibung: UCI_AnalyseMode Option deaktiviert Buch und setzt Contempt auf 0
#

# Finde das Projekt-Root-Verzeichnis
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Gehe nach oben, bis CMakeLists.txt gefunden wird
PROJECT_ROOT="$SCRIPT_DIR"
while [ ! -f "$PROJECT_ROOT/CMakeLists.txt" ]; do
    PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"
    # Sicherheitsabbruch, falls wir zu weit gehen
    if [ "$PROJECT_ROOT" = "/" ] || [ "$PROJECT_ROOT" = "." ]; then
        echo "ERROR: Projekt-Root nicht gefunden"
        exit 1
    fi
done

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
TEST_NAME="EXT-40: Analysemodus"
SPEC_ID="EXT-40"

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

# Check if sice binary exists
if [ -z "$SICE_BIN" ] || [ ! -f "$SICE_BIN" ]; then
    echo -e "${RED}ERROR${NC}: SiCE binary not found"
    echo "Searched paths:"
    for path in "${SICE_PATHS[@]}"; do
        echo "  - $path"
    done
    exit 1
fi

echo "Using SiCE binary: $SICE_BIN"
echo "=============================================="
echo "SiCE Test: $TEST_NAME"
echo "SPEC ID: $SPEC_ID"
echo "=============================================="
echo ""

# Test 1: Check UCI_AnalyseMode option exists in uci output
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo "Test 1: UCI_AnalyseMode option exists..."

output=$(run_engine "uci")

check_output "$output" "UCI_AnalyseMode" \
    "UCI_AnalyseMode option is listed in UCI output"

# Test 2: Set UCI_AnalyseMode to true
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 2: Set UCI_AnalyseMode to true..."

output=$(run_engine "uci\nsetoption name UCI_AnalyseMode value true\nisready\nquit")

check_output "$output" "readyok" \
    "Engine accepts UCI_AnalyseMode = true"

# Test 3: Set UCI_AnalyseMode to false
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 3: Set UCI_AnalyseMode to false..."

output=$(run_engine "uci\nsetoption name UCI_AnalyseMode value false\nisready\nquit")

check_output "$output" "readyok" \
    "Engine accepts UCI_AnalyseMode = false"

# Test 4: UCI_AnalyseMode is check type
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 4: UCI_AnalyseMode is check type..."

output=$(run_engine "uci")

check_output "$output" "UCI_AnalyseMode.*check" \
    "UCI_AnalyseMode is check type"

# Test 5: UCI_AnalyseMode default is false
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 5: UCI_AnalyseMode default is false..."

check_output "$output" "UCI_AnalyseMode.*default false" \
    "UCI_AnalyseMode default value is false"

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
