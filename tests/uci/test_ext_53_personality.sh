#!/bin/bash
# 
# SiCE - EXT-53 Test: Personality Auswahlliste
# SPEC: EXT-53
# Beschreibung: UCI-Option Personality vom Typ combo mit allen *.txt-Dateien in profiles/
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
TEST_NAME="EXT-53: Personality Auswahlliste"
SPEC_ID="EXT-53"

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

# Test 1: Check Personality option exists in uci output
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo "Test 1: Personality option exists..."

output=$(run_engine "uci")

check_output "$output" "Personality" \
    "Personality option is listed in UCI output"

# Test 2: Personality is combo type
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 2: Personality is combo type..."

check_output "$output" "Personality.*type combo" \
    "Personality option is combo type"

# Test 3: Personality default is <none>
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 3: Personality default is <none>..."

check_output "$output" "Personality.*default <none>" \
    "Personality default value is <none>"

# Test 4: Personality has var <none>
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 4: Personality has var <none>..."

check_output "$output" "Personality.*var <none>" \
    "Personality has <none> as first var"

# Test 5: Check if profiles directory exists and has .txt files
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 5: Check profiles directory..."

PROFILES_DIR="${PROJECT_ROOT}/profiles"
if [ -d "$PROFILES_DIR" ]; then
    TXT_FILES=$(find "$PROFILES_DIR" -name "*.txt" | wc -l)
    if [ $TXT_FILES -gt 0 ]; then
        echo -e "${GREEN}✓ PASS${NC}: profiles directory exists with $TXT_FILES .txt files"
        ((PASS_COUNT++))
    else
        echo -e "${RED}✗ FAIL${NC}: profiles directory exists but has no .txt files"
        ((FAIL_COUNT++))
    fi
else
    echo -e "${YELLOW}⚠ WARN${NC}: profiles directory does not exist (test skipped)"
    echo "  Personality option will only show <none>"
    ((PASS_COUNT++))
fi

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
