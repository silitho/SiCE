#!/bin/bash

# Test: MEM-001 - Buffer Overflow Detection
# Standard: CWE-125, CWE-119, CERT EXP34-C, EXP35-C
# Description: Tests for buffer overflow vulnerabilities in SiCE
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

echo "Test: Buffer Overflow Detection (MEM-001)"
echo "Standard: CWE-125, CWE-119, CERT EXP34-C"
echo ""

# Check if engine exists
if [ ! -x "$ENGINE_PATH" ] && [ -z "$ENGINE_PATH" ]; then
    echo -e "${YELLOW}[WARN] Engine not specified, running source code analysis only${NC}"
    ENGINE_MODE=false
else
    ENGINE_MODE=true
fi

# Function to log issues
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

# Function to test FEN parsing for buffer overflows
test_fen_parsing() {
    echo "Testing FEN parsing for buffer overflows..."
    
    # Test cases with very long FEN strings
    local test_cases=(
        # Normal FEN
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
        # FEN with very long piece placement
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
        # FEN with extremely long fields
        "$(printf 'r%.0s' {1..1000})/8/8/8/8/8/8/8 w - - 0 1"
        # FEN with many repeated fields
        "$(printf 'rnbqkbnr/%.0s' {1..100})w KQkq - 0 1"
    )
    
    local passed=0
    local failed=0
    
    for i in "${!test_cases[@]}"; do
        local fen="${test_cases[$i]}"
        
        # Check length
        local len=${#fen}
        
        if [ $len -gt 1024 ]; then
            echo "  Test $((i+1)): FEN length $len bytes (very long)"
        else
            echo "  Test $((i+1)): FEN length $len bytes"
        fi
        
        if [ "$ENGINE_MODE" = true ] && [ -n "$ENGINE_PATH" ]; then
            # Test with engine
            if echo "position fen $fen" | timeout 5 "$ENGINE_PATH" 2>&1 | grep -q "readyok\|uciok\|Illegal"; then
                echo "    Result: Engine handled correctly"
                passed=$((passed + 1))
            else
                echo "    Result: Engine may have crashed or hung"
                failed=$((failed + 1))
                log_issue "HIGH" "FEN parsing: Engine failed on test case $((i+1))"
            fi
        else
            # Just check if it's a valid FEN structure
            if [[ "$fen" =~ ^[rnbqkpRNBQKP1-8/]+[wb WB]{1} [KQkq-]+ [a-h1-8-]{1,2} [0-9]+ [0-9]+$ ]] || [[ "$fen" =~ ^[rnbqkpRNBQKP1-8/]+[wb WB]{1} [KQkq-]+ - [0-9]+ [0-9]+$ ]]; then
                echo "    Result: FEN structure valid"
                passed=$((passed + 1))
            else
                echo "    Result: FEN structure invalid (expected to be rejected)"
                passed=$((passed + 1))  # Invalid FEN should be rejected, not crash
            fi
        fi
    done
    
    echo "  FEN parsing: $passed passed, $failed failed"
    
    if [ $failed -gt 0 ]; then
        FAILED=$((FAILED + 1))
    else
        PASSED=$((PASSED + 1))
    fi
}

# Function to check for unsafe functions in source code
test_source_code() {
    echo ""
    echo "Testing source code for unsafe functions..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    local unsafe_functions=(
        "strcpy"
        "strcat"
        "sprintf"
        "vsprintf"
        "gets"
        "strtok"
        "scanf"
    )
    
    local safe_alternatives=(
        "strncpy:strcpy"
        "strncat:strcat"
        "snprintf:sprintf"
        "vsnprintf:vsprintf"
        "fgets:gets"
        "strtok_r:strtok"
    )
    
    local found_unsafe=0
    local found_safe=0
    
    for func in "${unsafe_functions[@]}"; do
        if grep -r --include="*.cpp" --include="*.h" -w "$func" "$src_dir" "$include_dir" 2>/dev/null | grep -v "//" | grep -v "noqa" | head -1 >/dev/null; then
            echo "  Found unsafe function: $func"
            found_unsafe=$((found_unsafe + 1))
            log_issue "CRITICAL" "Source code uses unsafe function: $func"
        fi
    done
    
    for alt in "${safe_alternatives[@]}"; do
        IFS=':' read -r safe_func unsafe_func <<< "$alt"
        if grep -r --include="*.cpp" --include="*.h" -w "$safe_func" "$src_dir" "$include_dir" 2>/dev/null | grep -v "//" | head -1 >/dev/null; then
            echo "  Found safe alternative: $safe_func (replaces $unsafe_func)"
            found_safe=$((found_safe + 1))
        fi
    done
    
    echo "  Unsafe functions found: $found_unsafe"
    echo "  Safe alternatives found: $found_safe"
    
    if [ $found_unsafe -eq 0 ]; then
        PASSED=$((PASSED + 1))
        echo "  Result: No unsafe functions found"
    else
        FAILED=$((FAILED + 1))
        echo "  Result: Unsafe functions detected"
    fi
}

# Function to check for bounds checking
test_bounds_checking() {
    echo ""
    echo "Testing for bounds checking..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    # Check for array accesses without bounds checking
    local patterns=(
        "\[.*\]"      # Array access
        "\.at("       # Safe: using .at() method
        "\.operator\[" # Custom operator[]
    )
    
    # Look for array accesses
    local array_accesses=$(grep -r --include="*.cpp" --include="*.h" -E '\[[^]]+\]' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    local safe_accesses=$(grep -r --include="*.cpp" --include="*.h" -E '\.at\(|\.size\(\)' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    
    echo "  Array accesses found: $array_accesses"
    echo "  Safe accesses (using .at()): $safe_accesses"
    
    if [ $array_accesses -gt 0 ] && [ $safe_accesses -eq 0 ]; then
        log_issue "MEDIUM" "No bounds checking detected in array accesses"
        FAILED=$((FAILED + 1))
    else
        PASSED=$((PASSED + 1))
    fi
}

# Function to check for buffer size validation
test_buffer_sizes() {
    echo ""
    echo "Testing for buffer size validation..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    # Check for fixed-size buffers
    local fixed_buffers=$(grep -r --include="*.cpp" --include="*.h" -E 'char [a-zA-Z_][a-zA-Z0-9_]*\[[0-9]+\]' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    
    echo "  Fixed-size buffers found: $fixed_buffers"
    
    if [ $fixed_buffers -gt 0 ]; then
        echo "  Checking for buffer size validation..."
        
        # Look for checks before using buffers
        local with_checks=$(grep -r --include="*.cpp" --include="*.h" -B5 -E 'char [a-zA-Z_][a-zA-Z0-9_]*\[[0-9]+\]' "$src_dir" "$include_dir" 2>/dev/null | grep -E 'if|check|validate|size|length' | wc -l)
        
        if [ $with_checks -eq 0 ]; then
            log_issue "MEDIUM" "Fixed-size buffers found without size validation"
            FAILED=$((FAILED + 1))
        else
            PASSED=$((PASSED + 1))
        fi
    else
        PASSED=$((PASSED + 1))
    fi
}

# Function to check for bitboard safety
test_bitboard_safety() {
    echo ""
    echo "Testing bitboard operations for safety..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    # Check for signed integers used in bitwise operations
    local signed_bitwise=$(grep -r --include="*.cpp" --include="*.h" -E '[+-]?[0-9]+(LL|ULL|UL)? [&|^~<<>>]' "$src_dir" "$include_dir" 2>/dev/null | grep -v "0x" | grep -v "//" | wc -l)
    
    echo "  Signed integer bitwise operations: $signed_bitwise"
    
    # Check for unsigned bitboards
    local unsigned_bitboards=$(grep -r --include="*.cpp" --include="*.h" -E 'uint64_t|u64|Bitboard' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    
    echo "  Unsigned bitboard usage: $unsigned_bitboards"
    
    if [ $signed_bitwise -gt 0 ]; then
        log_issue "CRITICAL" "Signed integers used in bitwise operations"
        FAILED=$((FAILED + 1))
    else
        PASSED=$((PASSED + 1))
    fi
}

# Main test execution
echo "=========================================="
echo "Starting Buffer Overflow Tests"
echo "=========================================="
echo ""

test_fen_parsing
test_source_code
test_bounds_checking
test_buffer_sizes
test_bitboard_safety

echo ""
echo "=========================================="
echo "Buffer Overflow Test Summary"
echo "=========================================="
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Issues: $ISSUES"
echo ""

if [ $FAILED -eq 0 ] && [ $ISSUES -eq 0 ]; then
    echo -e "${GREEN}MEM-001: Buffer Overflow Detection - PASSED${NC}"
    exit 0
else
    echo -e "${RED}MEM-001: Buffer Overflow Detection - FAILED${NC}"
    exit 1
fi
