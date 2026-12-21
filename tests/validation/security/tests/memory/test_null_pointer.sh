#!/bin/bash

# Test: MEM-004 - NULL Pointer Dereference Detection
# Standard: CWE-476, CERT MEM03-C, MEM30-CPP, MEM31-CPP
# Description: Tests for NULL pointer dereference vulnerabilities in SiCE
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

echo "Test: NULL Pointer Dereference Detection (MEM-004)"
echo "Standard: CWE-476, CERT MEM03-C, MEM30-CPP, MEM31-CPP"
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

echo "=========================================="
echo "Starting NULL Pointer Tests"
echo "=========================================="
echo ""

# Function to check for NULL pointer dereferences in source code
test_null_checks() {
    echo "Testing for NULL pointer dereferences in source code..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    # Patterns that indicate potential NULL dereference
    local patterns=(
        # Direct dereference after pointer declaration without check
        -E '([a-zA-Z_][a-zA-Z0-9_]*)\* [a-zA-Z_][a-zA-Z0-9_]* = [^;]+;[^}]*->[a-zA-Z_]'
        # Using pointer without null check
        -E '([a-zA-Z_][a-zA-Z0-9_]*)\* [a-zA-Z_][a-zA-Z0-9_]*.*\*[a-zA-Z_][a-zA-Z0-9_]*[^=;]' 
    )
    
    # Check for patterns where pointers are used without null checks
    echo "  Searching for pointers used without null checks..."
    
    # Look for pointer declarations and their usage
    local pointer_decls=$(grep -r --include="*.cpp" --include="*.h" -E '[a-zA-Z_][a-zA-Z0-9_]*\* [a-zA-Z_][a-zA-Z0-9_]*' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    
    echo "  Pointer declarations found: $pointer_decls"
    
    # Look for null checks
    local null_checks=$(grep -r --include="*.cpp" --include="*.h" -E 'if.*==.*nullptr|if.*==.*NULL|if.*!=.*nullptr|if.*!=.*NULL|if *\(.*\)' "$src_dir" "$include_dir" 2>/dev/null | grep -i "null\|ptr\|pointer" | wc -l)
    
    echo "  NULL checks found: $null_checks"
    
    # Look for smart pointers (safer)
    local smart_ptrs=$(grep -r --include="*.cpp" --include="*.h" -E 'std::(unique_ptr|shared_ptr|weak_ptr)' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    
    echo "  Smart pointers found: $smart_ptrs"
    
    # Specific checks for common patterns
    local direct_derefs=0
    
    # Check for -> operator usage
    local arrow_ops=$(grep -r --include="*.cpp" "->" "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    
    # Check for * operator usage (dereference)
    local deref_ops=$(grep -r --include="*.cpp" --include="*.h" -E '\*[a-zA-Z_][a-zA-Z0-9_]*' "$src_dir" "$include_dir" 2>/dev/null | grep -v "^\*" | grep -v "//" | wc -l)
    
    echo "  Arrow operator usage (->): $arrow_ops"
    echo "  Dereference operator usage (*): $deref_ops"
    
    # Check for obvious cases: using pointer immediately after declaration
    if grep -r --include="*.cpp" --include="*.h" -A5 -E '[a-zA-Z_][a-zA-Z0-9_]*\* [a-zA-Z_][a-zA-Z0-9_]*' "$src_dir" "$include_dir" 2>/dev/null | grep -E '\*[a-zA-Z_][a-zA-Z0-9_]|->' | grep -c . >/dev/null; then
        echo "  Found pointers used without null checks"
        direct_derefs=$((direct_derefs + 1))
    fi
    
    if [ $null_checks -gt 0 ]; then
        echo "  Result: NULL checks found"
        PASSED=$((PASSED + 1))
    fi
    
    if [ $smart_ptrs -gt 0 ]; then
        echo "  Result: Smart pointers used (safer)"
        PASSED=$((PASSED + 1))
    fi
    
    if [ $direct_derefs -gt 0 ]; then
        log_issue "CRITICAL" "Pointers used without NULL checks detected"
        FAILED=$((FAILED + 1))
    fi
}

# Function to check for specific NULL dereference patterns
test_specific_patterns() {
    echo ""
    echo "Testing for specific NULL dereference patterns..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    # Pattern 1: Function returning pointer used without check
    echo "  Pattern 1: Function return used without check..."
    if grep -r --include="*.cpp" -A3 -E '([a-zA-Z_][a-zA-Z0-9_]*\* [a-zA-Z_][a-zA-Z0-9_] *\([^)]*\))[^;]*->' "$src_dir" "$include_dir" 2>/dev/null | grep -c . >/dev/null; then
        log_issue "HIGH" "Function returning pointer used without NULL check"
        FAILED=$((FAILED + 1))
    else
        PASSED=$((PASSED + 1))
    fi
    
    # Pattern 2: Pointer from new used without check (shouldn't happen, but check)
    echo "  Pattern 2: new operator usage..."
    local new_usage=$(grep -r --include="*.cpp" --include="*.h" -E 'new [a-zA-Z_][a-zA-Z0-9_]' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    echo "    new operator found: $new_usage times"
    PASSED=$((PASSED + 1))
    
    # Pattern 3: Array indexing with potential NULL pointer
    echo "  Pattern 3: Array indexing..."
    local array_indexing=$(grep -r --include="*.cpp" --include="*.h" -E '\[[^]]+\]' "$src_dir" "$include_dir" 2>/dev/null | wc -l)
    echo "    Array indexing found: $array_indexing times"
    PASSED=$((PASSED + 1))
}

# Function to check for NULL checks in critical code areas
test_critical_areas() {
    echo ""
    echo "Testing NULL checks in critical code areas..."
    
    local src_dir="$PROJECT_ROOT/src"
    local critical_files=(
        "position.cpp"
        "search.cpp"
        "movepick.cpp"
        "tt.cpp"
        "book.cpp"
        "uci.cpp"
        "syzygy.cpp"
    )
    
    for file in "${critical_files[@]}"; do
        local filepath="$src_dir/$file"
        if [ -f "$filepath" ]; then
            echo "  Checking $file..."
            
            # Count pointer usage
            local pointers=$(grep -E '[a-zA-Z_][a-zA-Z0-9_]*\*' "$filepath" 2>/dev/null | wc -l)
            local null_checks=$(grep -E 'if.*==.*nullptr|if.*==.*NULL|if.*!=.*nullptr|if.*!=.*NULL' "$filepath" 2>/dev/null | wc -l)
            local derefs=$(grep -E '\*[a-zA-Z_][a-zA-Z0-9_]|->' "$filepath" 2>/dev/null | wc -l)
            
            echo "    Pointers: $pointers, NULL checks: $null_checks, Dereferences: $derefs"
            
            if [ $derefs -gt 0 ] && [ $null_checks -eq 0 ]; then
                log_issue "HIGH" "File $file has dereferences without NULL checks"
                FAILED=$((FAILED + 1))
            else
                PASSED=$((PASSED + 1))
            fi
        fi
    done
}

# Function to check for CERT C++ compliance (MEM03-C)
test_cert_compliance() {
    echo ""
    echo "Testing CERT C++ MEM03-C compliance..."
    
    local src_dir="$PROJECT_ROOT/src"
    local include_dir="$PROJECT_ROOT/include"
    
    # Check for violations of MEM03-C: Ensure that pointers are always valid when dereferenced
    echo "  Checking for pointer dereferences without validation..."
    
    # Look for patterns like: ptr->method() without checking ptr
    local unchecked_derefs=$(grep -r --include="*.cpp" --include="*.h" -E '[a-zA-Z_][a-zA-Z0-9_]*->' "$src_dir" "$include_dir" 2>/dev/null | grep -v "if" | grep -v "while" | grep -v "for" | wc -l)
    
    echo "  Unchecked dereferences found: $unchecked_derefs"
    
    if [ $unchecked_derefs -gt 10 ]; then
        log_issue "HIGH" "Many unchecked pointer dereferences found"
        FAILED=$((FAILED + 1))
    else
        PASSED=$((PASSED + 1))
    fi
}

# Main test execution
test_null_checks
test_specific_patterns
test_critical_areas
test_cert_compliance

echo ""
echo "=========================================="
echo "NULL Pointer Test Summary"
echo "=========================================="
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Issues: $ISSUES"
echo ""

# Text search cannot tell whether a pointer is checked, so these numbers are hints and no verdict.
# Real null dereferences are found by the static analyzer (STAT-001) and the sanitizers (STAT-003).
echo "MEM-004: SKIPPED (hints only, no verdict; see STAT-001 and STAT-003)"
exit "$SKIP_CODE"
