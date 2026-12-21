#!/bin/bash
# 
# SiCE - PRF-09 Test: Fehlende Profil-Datei
# SPEC: PRF-09
# Beschreibung: Fehlt die Datei, bleiben alle Werte unveraendert und SiCE meldet
#               `info string error: personality file not found: <Pfad>`.
#               Fehlerhafte Zeilen werden uebersprungen mit `info string warning: ...`.
#               Die Engine bleibt bedienbar (`isready` -> `readyok`).
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Gehe zwei Ebenen hoch, um zum Projekt-Root zu gelangen
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"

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

# Falls nicht gefunden, versuche mit which
if [ -z "$SICE_BIN" ]; then
    SICE_BIN=$(which sice 2>/dev/null)
fi

# Check if sice binary exists
if [ -z "$SICE_BIN" ] || [ ! -f "$SICE_BIN" ]; then
    echo "ERROR: SiCE binary not found"
    echo "Searched paths:"
    for path in "${SICE_PATHS[@]}"; do
        echo "  - $path"
    done
    echo ""
    echo "Please build SiCE first with:"
    echo "  cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release"
    exit 1
fi

echo "Using SiCE binary: $SICE_BIN"

# Test-Name und SPEC-ID
TEST_NAME="PRF-09: Missing Personality File"
SPEC_ID="PRF-09"

# Farbcodes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Ergebnisse
PASS_COUNT=0
FAIL_COUNT=0
TOTAL_TESTS=0

# Function to run engine with commands and capture output
run_engine() {
    local commands=("$@")
    local input=""
    for cmd in "${commands[@]}"; do
        input+="$cmd\n"
    done
    
    # Run engine with input and capture output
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

# Function to check if string does NOT exist in output
check_output_not() {
    local output="$1"
    local pattern="$2"
    local description="$3"
    if ! echo "$output" | grep -q "$pattern"; then
        echo -e "${GREEN}✓ PASS${NC}: $description"
        ((PASS_COUNT++))
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}: $description"
        echo -e "  Pattern should NOT exist: $pattern"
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

# Test 1: Load non-existent profile file and check error message
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo "Test 1: Loading non-existent profile file..."

output=$(run_engine "uci" "setoption name PersonalityFile value nonexistent_profile_12345.txt" "isready" "quit")

check_output "$output" "error: personality file not found: nonexistent_profile_12345.txt" \
    "Engine reports error for missing profile file"

# Test 2: Engine remains operational after error (check readyok)
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 2: Engine remains operational after missing file error..."

output=$(run_engine "uci" "setoption name PersonalityFile value nonexistent_profile_12345.txt" "isready" "quit")

check_output "$output" "readyok" \
    "Engine responds with readyok after missing file error"

# Test 3: Values remain unchanged after failed profile load
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 3: Values remain unchanged after failed profile load..."

output_before=$(run_engine "uci" "eval" "quit")
output_after=$(run_engine "uci" "setoption name PersonalityFile value nonexistent_profile_12345.txt" "eval" "quit")

# Extract eval output (remove uci and uciok lines)
eval_before=$(echo "$output_before" | grep -A 100 "eval" | grep -v "^uci$" | grep -v "^uciok$" | grep -v "^quit$" | head -25)
eval_after=$(echo "$output_after" | grep -A 100 "eval" | grep -v "^uci$" | grep -v "^uciok$" | grep -v "^quit$" | head -25)

if [ "$eval_before" = "$eval_after" ]; then
    echo -e "${GREEN}✓ PASS${NC}: Values remain unchanged after failed profile load"
    ((PASS_COUNT++))
else
    echo -e "${RED}✗ FAIL${NC}: Values changed after failed profile load"
    echo -e "  Before:\n$eval_before"
    echo -e "  After:\n$eval_after"
    ((FAIL_COUNT++))
fi

# Test 4: Absolute path to missing file
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 4: Absolute path to missing profile file..."

output=$(run_engine "uci" "setoption name PersonalityFile value /absolute/path/that/does/not/exist/profile.txt" "isready" "quit")

check_output "$output" "error: personality file not found: /absolute/path/that/does/not/exist/profile.txt" \
    "Engine reports error for missing absolute path profile file"

check_output "$output" "readyok" \
    "Engine responds with readyok after missing absolute path file error"

# Test 5: Relative path to missing file
TOTAL_TESTS=$((TOTAL_TESTS + 1))
echo ""
echo "Test 5: Relative path to missing profile file..."

output=$(run_engine "uci" "setoption name PersonalityFile value ./missing/relative/path/profile.txt" "isready" "quit")

check_output "$output" "error: personality file not found: ./missing/relative/path/profile.txt" \
    "Engine reports error for missing relative path profile file"

check_output "$output" "readyok" \
    "Engine responds with readyok after missing relative path file error"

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
