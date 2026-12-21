#!/bin/bash

# Test: INP-001 - FEN Validation
# Standard: CWE-20 (Improper Input Validation), CERT STR02-CPP
# Description: Tests for FEN string validation in SiCE
# Priority: CRITICAL

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common.sh"
PROJECT_ROOT="$PROJECT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASSED=0
FAILED=0
ISSUES=0

echo "Test: FEN Validation (INP-001)"
echo "Standard: CWE-20, CERT STR02-CPP"
echo ""

log_issue() {
    local severity="$1"
    local message="$2"
    ISSUES=$((ISSUES + 1))
    
    case "$severity" in
        CRITICAL) echo -e "${RED}[ISSUE:$severity] $message${NC}" ;;
        HIGH) echo -e "${RED}[ISSUE:$severity] $message${NC}" ;;
        MEDIUM) echo -e "${YELLOW}[ISSUE:$severity] $message${NC}" ;;
        LOW) echo -e "${YELLOW}[ISSUE:$severity] $message${NC}" ;;
    esac
}

require_engine

# SPEC ERR-01: an invalid FEN gives "info string error: invalid FEN", the engine stays usable.
# check_fen <valid|invalid|survive> <fen>
check_fen() {
    local expected="$1" fen="$2" out result="valid"
    local label="${fen:0:70} (length ${#fen})"
    if ! out=$(uci_run "position fen $fen" isready) || ! grep -q "readyok" <<< "$out"; then
        echo "  FAIL: engine crashed or hung: $label"
        log_issue "CRITICAL" "Engine did not survive a FEN (length: ${#fen})"
        FAILED=$((FAILED + 1))
        return
    fi
    grep -q "error: invalid FEN" <<< "$out" && result="invalid"
    if [ "$expected" = "survive" ] || [ "$expected" = "$result" ]; then
        echo "  OK ($result): $label"
        PASSED=$((PASSED + 1))
    else
        echo "  FAIL: expected $expected, engine says $result: $label"
        log_issue "HIGH" "Wrong FEN verdict"
        FAILED=$((FAILED + 1))
    fi
}

test_fen_validation() {
    local start="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR"
    echo "Valid FENs:"
    check_fen valid "$start w KQkq - 0 1"
    check_fen valid "$start b KQkq - 0 1"
    check_fen valid "$start w - - 0 1"
    check_fen valid "$start w KQ - 0 1"
    check_fen valid "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1"
    check_fen valid "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"
    echo ""
    echo "Invalid FENs:"
    check_fen invalid ""
    check_fen invalid "invalid"
    check_fen invalid "$start"
    check_fen invalid "$start w XQkq - 0 1"
    check_fen invalid "$start w KQkq - a 1"
    check_fen invalid "$start w KQkq - 0 x"
    check_fen invalid "$start w KQkq - -1 1"
    check_fen invalid "$start w KQkq - 151 1"
    check_fen invalid "$start w KQkq - 0 10000"
    check_fen invalid "rnbqkbnr/pppppppp/8/8/8/8/8/8 w KQkq - 0 1"
    echo ""
    echo "Not defined in the SPEC (missing fields, empty board), engine must only survive:"
    check_fen survive "$start w KQkq"
    check_fen survive "8/8/8/8/8/8/8/8 w - - 0 0"
    echo ""
    echo "Very long FENs (SPEC: over 128 characters is invalid):"
    check_fen invalid "$(printf 'r%.0s' {1..100})/8/8/8/8/8/8/8 w - - 0 1"
    check_fen invalid "$(printf 'r%.0s' {1..10000})/8/8/8/8/8/8/8 w - - 0 1"
    check_fen invalid "rnbqkbnr/$(printf 'p%.0s' {1..10000})/8/8/8/8/8/8 w - - 0 1"
    check_fen invalid "$(printf 'rnbqkbnr/%.0s' {1..1000})w KQkq - 0 1"
}

# Test source code for FEN parsing safety
test_source_code() {
    echo ""
    echo "Testing source code for FEN parsing safety..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    # Look for FEN parsing functions
    local fen_functions=(
        "parse_fen"
        "from_fen"
        "fen_to_position"
        "set_fen"
        "position.*fen"
    )
    
    echo "  Searching for FEN parsing code..."
    
    for pattern in "${fen_functions[@]}"; do
        if grep -r --include="*.cpp" --include="*.h" -i "$pattern" "$src_dir" "$include_dir" 2>/dev/null | grep -c . >/dev/null; then
            echo "    Found FEN parsing function: $pattern"
        fi
    done
    
    # Check for length validation in FEN parsing
    if grep -r --include="*.cpp" --include="*.h" -A10 -B5 "fen\|FEN" "$src_dir" "$include_dir" 2>/dev/null | grep -E "length|size|strncpy|sizeof|MAX" | grep -c . >/dev/null; then
        echo "  Found length validation in FEN parsing"
        PASSED=$((PASSED + 1))
    else
        log_issue "MEDIUM" "No length validation found in FEN parsing"
        FAILED=$((FAILED + 1))
    fi
    
    # Check for buffer size definitions
    if grep -r --include="*.cpp" --include="*.h" -E "MAX_FEN|FEN_MAX|FEN_SIZE|FEN_LENGTH" "$src_dir" "$include_dir" 2>/dev/null | grep -c . >/dev/null; then
        echo "  Found FEN buffer size definitions"
        PASSED=$((PASSED + 1))
    else
        log_issue "LOW" "No FEN buffer size constants found"
        PASSED=$((PASSED + 1))  # Not critical, but recommended
    fi
}

# Main test execution
echo "=========================================="
echo "Starting FEN Validation Tests"
echo "=========================================="
echo ""

test_fen_validation
test_source_code

echo ""
echo "=========================================="
echo "FEN Validation Test Summary"
echo "=========================================="
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Issues: $ISSUES"
echo ""

if [ $FAILED -eq 0 ] && [ $ISSUES -eq 0 ]; then
    echo -e "${GREEN}INP-001: FEN Validation - PASSED${NC}"
    exit 0
else
    echo -e "${RED}INP-001: FEN Validation - FAILED${NC}"
    exit 1
fi
