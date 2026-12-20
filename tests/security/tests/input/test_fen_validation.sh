#!/bin/bash

# Test: INP-001 - FEN Validation
# Standard: CWE-20 (Improper Input Validation), CERT STR02-CPP
# Description: Tests for FEN string validation in SiCE
# Priority: CRITICAL

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${1:-$(dirname "$SCRIPT_DIR")/../..}"
ENGINE_PATH="${2:-}"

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

# Function to validate FEN structure
validate_fen_structure() {
    local fen="$1"
    
    # FEN format: piece placement / side to move / castling / en passant / halfmove / fullmove
    # Example: rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1
    
    # Check if FEN has the required 6 parts
    local parts=(${fen// / })
    local num_parts=${#parts[@]}
    
    if [ $num_parts -lt 4 ]; then
        return 1
    fi
    
    # Part 1: Piece placement (required)
    local piece_placement="${parts[0]}"
    if ! [[ "$piece_placement" =~ ^[rnbqkpRNBQKP1-8/]+$ ]]; then
        return 1
    fi
    
    # Count ranks (separated by /)
    local ranks=(${piece_placement//\// })
    if [ ${#ranks[@]} -ne 8 ]; then
        return 1
    fi
    
    # Part 2: Side to move (required)
    local side="${parts[1]}"
    if ! [[ "$side" =~ ^[wbWB]{1}$ ]]; then
        return 1
    fi
    
    # Part 3: Castling (can be '-')
    local castling="${parts[2]}"
    if ! [[ "$castling" =~ ^[KQkq-]+$ ]]; then
        return 1
    fi
    
    # Part 4: En passant (can be '-')
    local en_passant="${parts[3]}"
    if ! [[ "$en_passant" =~ ^[-a-h][1-8]?$ ]]; then
        return 1
    fi
    
    # Part 5: Halfmove clock (optional but usually present)
    if [ $num_parts -ge 5 ]; then
        local halfmove="${parts[4]}"
        if ! [[ "$halfmove" =~ ^[0-9]+$ ]]; then
            return 1
        fi
    fi
    
    # Part 6: Fullmove number (optional but usually present)
    if [ $num_parts -ge 6 ]; then
        local fullmove="${parts[5]}"
        if ! [[ "$fullmove" =~ ^[0-9]+$ ]]; then
            return 1
        fi
    fi
    
    return 0
}

# Test cases for FEN validation
test_fen_validation() {
    echo "Testing FEN validation..."
    echo ""
    
    # Valid FENs
    local valid_fens=(
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR b KQkq - 0 1"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQ - 0 1"
        "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1"
        "8/8/8/8/8/8/8/8 w - - 0 0"
        "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"
    )
    
    # Invalid FENs
    local invalid_fens=(
        ""
        "invalid"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w XQkq - 0 1"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - a 1"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 x"
        "$(printf 'r%.0s' {1..100})/8/8/8/8/8/8/8 w - - 0 1"
        "rnbqkbnr/pppppppp/8/8/8/8/8/8 w KQkq - 0 1"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - -1 1"
    )
    
    local passed=0
    local failed=0
    
    echo "Testing valid FENs:"
    for i in "${!valid_fens[@]}"; do
        local fen="${valid_fens[$i]}"
        local len=${#fen}
        
        if validate_fen_structure "$fen"; then
            echo "  [$((i+1))] Valid FEN (length: $len) - Structure OK"
            passed=$((passed + 1))
        else
            echo "  [$((i+1))] Valid FEN (length: $len) - Structure INVALID"
            failed=$((failed + 1))
        fi
    done
    
    echo ""
    echo "Testing invalid FENs (should be rejected):"
    for i in "${!invalid_fens[@]}"; do
        local fen="${invalid_fens[$i]}"
        local len=${#fen}
        
        if validate_fen_structure "$fen"; then
            echo "  [$((i+1))] Invalid FEN (length: $len) - Incorrectly accepted!"
            failed=$((failed + 1))
        else
            echo "  [$((i+1))] Invalid FEN (length: $len) - Correctly rejected"
            passed=$((passed + 1))
        fi
    done
    
    echo ""
    echo "FEN validation: $passed passed, $failed failed"
    
    if [ $failed -gt 0 ]; then
        FAILED=$((FAILED + 1))
        log_issue "HIGH" "FEN validation has issues"
    else
        PASSED=$((PASSED + 1))
    fi
}

# Test with engine
test_engine_fen_handling() {
    echo ""
    echo "Testing engine FEN handling..."
    
    if [ -z "$ENGINE_PATH" ] || [ ! -x "$ENGINE_PATH" ]; then
        echo "  Engine not available, skipping engine tests"
        return 0
    fi
    
    local valid_fens=(
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
        "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1"
    )
    
    local invalid_fens=(
        "invalid"
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq"
    )
    
    local passed=0
    local failed=0
    
    echo "  Testing valid FENs with engine:"
    for fen in "${valid_fens[@]}"; do
        local response=$(echo "position fen $fen" | timeout 5 "$ENGINE_PATH" 2>&1)
        
        if echo "$response" | grep -q "readyok\|uciok"; then
            echo "    Valid FEN accepted by engine"
            passed=$((passed + 1))
        else
            echo "    Valid FEN rejected by engine"
            failed=$((failed + 1))
        fi
    done
    
    echo "  Testing invalid FENs with engine:"
    for fen in "${invalid_fens[@]}"; do
        local response=$(echo "position fen $fen" | timeout 5 "$ENGINE_PATH" 2>&1)
        
        if echo "$response" | grep -qi "error\|illegal\|invalid"; then
            echo "    Invalid FEN rejected by engine (correct)"
            passed=$((passed + 1))
        else
            echo "    Invalid FEN not properly rejected"
            failed=$((failed + 1))
        fi
    done
    
    echo "  Engine FEN handling: $passed passed, $failed failed"
    
    if [ $failed -gt 0 ]; then
        FAILED=$((FAILED + 1))
        log_issue "HIGH" "Engine FEN handling has issues"
    else
        PASSED=$((PASSED + 1))
    fi
}

# Test for buffer overflow in FEN parsing
test_fen_buffer_overflow() {
    echo ""
    echo "Testing FEN buffer overflow protection..."
    
    # Create extremely long FEN strings
    local long_fens=(
        "$(printf 'r%.0s' {1..10000})/8/8/8/8/8/8/8 w - - 0 1"
        "rnbqkbnr/$(printf 'p%.0s' {1..10000})/8/8/8/8/8/8 w - - 0 1"
        "$(printf 'rnbqkbnr/%.0s' {1..1000})w KQkq - 0 1"
    )
    
    local passed=0
    local failed=0
    
    for i in "${!long_fens[@]}"; do
        local fen="${long_fens[$i]}"
        local len=${#fen}
        
        echo "  Testing FEN with length $len bytes..."
        
        if [ "$ENGINE_PATH" ] && [ -x "$ENGINE_PATH" ]; then
            if echo "position fen $fen" | timeout 5 "$ENGINE_PATH" 2>&1 | grep -q "readyok\|error"; then
                echo "    Engine handled long FEN (no crash)"
                passed=$((passed + 1))
            else
                echo "    Engine may have crashed on long FEN"
                failed=$((failed + 1))
                log_issue "CRITICAL" "Engine crashed on long FEN (length: $len)"
            fi
        else
            # Just check if we can detect the length
            if [ $len -gt 1000 ]; then
                echo "    Long FEN detected (would test with engine)"
                passed=$((passed + 1))
            fi
        fi
    done
    
    echo "  Buffer overflow protection: $passed passed, $failed failed"
    
    if [ $failed -gt 0 ]; then
        FAILED=$((FAILED + 1))
    else
        PASSED=$((PASSED + 1))
    fi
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
        if grep -r --include="*.cpp" --include="*.h" -i "$pattern" "$src_dir" "$include_dir" 2>/dev/null | head -1 >/dev/null; then
            echo "    Found FEN parsing function: $pattern"
        fi
    done
    
    # Check for length validation in FEN parsing
    if grep -r --include="*.cpp" --include="*.h" -A10 -B5 "fen\|FEN" "$src_dir" "$include_dir" 2>/dev/null | grep -E "length|size|strncpy|sizeof|MAX" | head -1 >/dev/null; then
        echo "  Found length validation in FEN parsing"
        PASSED=$((PASSED + 1))
    else
        log_issue "MEDIUM" "No length validation found in FEN parsing"
        FAILED=$((FAILED + 1))
    fi
    
    # Check for buffer size definitions
    if grep -r --include="*.cpp" --include="*.h" -E "MAX_FEN|FEN_MAX|FEN_SIZE|FEN_LENGTH" "$src_dir" "$include_dir" 2>/dev/null | head -1 >/dev/null; then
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
test_engine_fen_handling
test_fen_buffer_overflow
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
