#!/bin/bash

# Test: STAT-003/004/005/006 - Sanitizer Tests
# Standard: CWE-125, CWE-476, CWE-416, CWE-119, CERT various
# Description: Runs AddressSanitizer, UndefinedBehaviorSanitizer, ThreadSanitizer, MemorySanitizer
# Priority: CRITICAL

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${1:-$(cd "$SCRIPT_DIR/../../../.." && pwd)}"
ENGINE_PATH="${2:-}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASSED=0
FAILED=0
ISSUES=0

echo "Test: Sanitizer Tests (STAT-003/004/005/006)"
echo "Standard: CWE-125, CWE-476, CWE-416, CWE-119, CERT MEM03-C, MEM30-CPP"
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
echo "Starting Sanitizer Tests"
echo "=========================================="
echo ""

# Check compiler support for sanitizers
check_sanitizer_support() {
    local sanitizer="$1"
    local flag="$2"
    
    echo "  Checking $sanitizer support..."
    
    # Create a test program
    cat > /tmp/test_sanitizer.cpp << 'EOF'
int main() { return 0; }
EOF
    
    if clang++ -fsanitize="$sanitizer" /tmp/test_sanitizer.cpp -o /tmp/test_sanitizer 2>&1 | grep -q "error\|not supported"; then
        echo "    $sanitizer: NOT SUPPORTED"
        rm -f /tmp/test_sanitizer.cpp /tmp/test_sanitizer
        return 1
    else
        echo "    $sanitizer: SUPPORTED"
        rm -f /tmp/test_sanitizer.cpp /tmp/test_sanitizer
        return 0
    fi
}

# Check which sanitizers are available
ADDRESS_SANITIZER=false
UNDEFINED_SANITIZER=false
THREAD_SANITIZER=false
MEMORY_SANITIZER=false

if check_sanitizer_support "address" "-fsanitize=address"; then
    ADDRESS_SANITIZER=true
fi

if check_sanitizer_support "undefined" "-fsanitize=undefined"; then
    UNDEFINED_SANITIZER=true
fi

if check_sanitizer_support "thread" "-fsanitize=thread"; then
    THREAD_SANITIZER=true
fi

if check_sanitizer_support "memory" "-fsanitize=memory"; then
    MEMORY_SANITIZER=true
fi

echo ""

# Function to build with sanitizer
build_with_sanitizer() {
    local sanitizer="$1"
    local build_dir="$PROJECT_ROOT/build/sanitizers/$sanitizer"
    
    echo "Building with $sanitizer sanitizer..."
    
    mkdir -p "$build_dir"
    cd "$PROJECT_ROOT"
    
    # Use the SICE_SANITIZE cache variable as defined in CMakeLists.txt
    if cmake -B "$build_dir" \
        -DCMAKE_BUILD_TYPE=Debug \
        -DSICE_SANITIZE="$sanitizer" \
        -DSICE_ARCH=generic \
        2>&1 | grep -q "Build files have been written"; then
        
        if cmake --build "$build_dir" --config Debug 2>&1; then
            echo "  Build successful"
            return 0
        else
            echo "  Build failed"
            return 1
        fi
    else
        echo "  CMake configuration failed"
        return 1
    fi
}

# Function to run AddressSanitizer
test_address_sanitizer() {
    if [ "$ADDRESS_SANITIZER" = false ]; then
        echo "AddressSanitizer not supported, skipping"
        return 0
    fi
    
    echo ""
    echo "=========================================="
    echo "Testing AddressSanitizer (STAT-003)"
    echo "=========================================="
    echo ""
    
    local build_dir="$PROJECT_ROOT/build/sanitizers/address"
    local engine_path="$build_dir/sice"
    
    if [ ! -x "$engine_path" ]; then
        if ! build_with_sanitizer "address"; then
            echo "Failed to build with AddressSanitizer"
            return 1
        fi
    fi
    
    echo "Running tests with AddressSanitizer..."
    
    # Test 1: Normal operation
    echo "  Test 1: Normal UCI commands..."
    if echo "uci\nisready\nucinewgame\nposition startpos\ngo depth 1\nquit" | \
        timeout 10 "$engine_path" 2>&1 | grep -q "uciok\|readyok"; then
        echo "    Normal operation: PASSED"
        PASSED=$((PASSED + 1))
    else
        echo "    Normal operation: FAILED"
        FAILED=$((FAILED + 1))
    fi
    
    # Test 2: Invalid FEN (should not crash)
    echo "  Test 2: Invalid FEN handling..."
    if echo "uci\nposition fen invalid\nisready\nquit" | \
        timeout 10 "$engine_path" 2>&1 | grep -q "error\|uciok"; then
        echo "    Invalid FEN: PASSED (handled gracefully)"
        PASSED=$((PASSED + 1))
    else
        echo "    Invalid FEN: FAILED"
        FAILED=$((FAILED + 1))
    fi
    
    # Test 3: Buffer overflow test with long FEN
    echo "  Test 3: Long FEN handling..."
    local long_fen=$(printf 'r%.0s' {1..10000})
    if echo "uci\nposition fen $long_fen\nisready\nquit" | \
        timeout 10 "$engine_path" 2>&1 | grep -q "error\|uciok\|readyok"; then
        echo "    Long FEN: PASSED (handled gracefully)"
        PASSED=$((PASSED + 1))
    else
        echo "    Long FEN: FAILED (possible crash)"
        FAILED=$((FAILED + 1))
        log_issue "CRITICAL" "AddressSanitizer: Possible buffer overflow with long FEN"
    fi
    
    # Test 4: Perft (exercise move generation)
    echo "  Test 4: Perft test..."
    if echo "uci\nucinewgame\nposition startpos\ndivide 3\nquit" | \
        timeout 10 "$engine_path" 2>&1 | grep -q "Nodes:"; then
        echo "    Perft: PASSED"
        PASSED=$((PASSED + 1))
    else
        echo "    Perft: FAILED"
        FAILED=$((FAILED + 1))
    fi
    
    # Check for memory errors in log
    echo ""
    echo "  Checking for memory errors..."
    
    # Run a comprehensive test
    local asan_log=$(echo "uci\nucinewgame\nposition startpos\ngo depth 5\nquit" | \
        timeout 30 "$engine_path" 2>&1)
    
    if echo "$asan_log" | grep -q "ERROR: AddressSanitizer\|heap-buffer-overflow\|stack-buffer-overflow\|global-buffer-overflow\|use-after-free\|double-free"; then
        echo "    Memory errors detected!"
        FAILED=$((FAILED + 1))
        
        # Extract error details
        local errors=$(echo "$asan_log" | grep "ERROR:")
        for error in $errors; do
            log_issue "CRITICAL" "AddressSanitizer: $error"
        done
    else
        echo "    No memory errors detected"
        PASSED=$((PASSED + 1))
    fi
}

# Function to run UndefinedBehaviorSanitizer
test_undefined_sanitizer() {
    if [ "$UNDEFINED_SANITIZER" = false ]; then
        echo "UndefinedBehaviorSanitizer not supported, skipping"
        return 0
    fi
    
    echo ""
    echo "=========================================="
    echo "Testing UndefinedBehaviorSanitizer (STAT-004)"
    echo "=========================================="
    echo ""
    
    local build_dir="$PROJECT_ROOT/build/sanitizers/undefined"
    local engine_path="$build_dir/sice"
    
    if [ ! -x "$engine_path" ]; then
        if ! build_with_sanitizer "undefined"; then
            echo "Failed to build with UndefinedBehaviorSanitizer"
            return 1
        fi
    fi
    
    echo "Running tests with UndefinedBehaviorSanitizer..."
    
    # Test 1: Normal operation
    echo "  Test 1: Normal operation..."
    local ubsan_log=$(echo "uci\nisready\nucinewgame\nposition startpos\ngo depth 2\nquit" | \
        timeout 30 "$engine_path" 2>&1)
    
    if echo "$ubsan_log" | grep -q "runtime error:"; then
        echo "    Undefined behavior detected!"
        FAILED=$((FAILED + 1))
        
        local errors=$(echo "$ubsan_log" | grep "runtime error:")
        for error in $errors; do
            log_issue "CRITICAL" "UndefinedBehaviorSanitizer: $error"
        done
    else
        echo "    No undefined behavior detected"
        PASSED=$((PASSED + 1))
    fi
    
    # Test 2: Integer overflow in search
    echo "  Test 2: Deep search (check for integer overflow)..."
    local ubsan_log2=$(echo "uci\nucinewgame\nposition startpos\ngo depth 10\nquit" | \
        timeout 60 "$engine_path" 2>&1)
    
    if echo "$ubsan_log2" | grep -q "runtime error:"; then
        echo "    Undefined behavior detected in deep search!"
        FAILED=$((FAILED + 1))
        
        local errors=$(echo "$ubsan_log2" | grep "runtime error:")
        for error in $errors; do
            log_issue "CRITICAL" "UndefinedBehaviorSanitizer: $error"
        done
    else
        echo "    No undefined behavior in deep search"
        PASSED=$((PASSED + 1))
    fi
}

# Function to run ThreadSanitizer
test_thread_sanitizer() {
    if [ "$THREAD_SANITIZER" = false ]; then
        echo "ThreadSanitizer not supported, skipping"
        return 0
    fi
    
    echo ""
    echo "=========================================="
    echo "Testing ThreadSanitizer (STAT-005)"
    echo "=========================================="
    echo ""
    
    local build_dir="$PROJECT_ROOT/build/sanitizers/thread"
    local engine_path="$build_dir/sice"
    
    if [ ! -x "$engine_path" ]; then
        if ! build_with_sanitizer "thread"; then
            echo "Failed to build with ThreadSanitizer"
            return 1
        fi
    fi
    
    echo "Running tests with ThreadSanitizer..."
    
    # Test 1: Multi-threaded search
    echo "  Test 1: Multi-threaded search..."
    local tsan_log=$(echo "uci\nsetoption name Threads value 4\nucinewgame\nposition startpos\ngo depth 3\nquit" | \
        timeout 60 "$engine_path" 2>&1)
    
    if echo "$tsan_log" | grep -q "WARNING: ThreadSanitizer\|data race\|deadlock"; then
        echo "    Threading issues detected!"
        FAILED=$((FAILED + 1))
        
        local errors=$(echo "$tsan_log" | grep "WARNING:")
        for error in $errors; do
            log_issue "CRITICAL" "ThreadSanitizer: $error"
        done
    else
        echo "    No threading issues detected"
        PASSED=$((PASSED + 1))
    fi
    
    # Test 2: Lazy SMP with multiple threads
    echo "  Test 2: Lazy SMP stress test..."
    local tsan_log2=$(echo "uci\nsetoption name Threads value 8\nucinewgame\nposition startpos\ngo movetime 1000\nquit" | \
        timeout 60 "$engine_path" 2>&1)
    
    if echo "$tsan_log2" | grep -q "WARNING: ThreadSanitizer\|data race"; then
        echo "    Threading issues detected in stress test!"
        FAILED=$((FAILED + 1))
        
        local errors=$(echo "$tsan_log2" | grep "WARNING:")
        for error in $errors; do
            log_issue "HIGH" "ThreadSanitizer: $error"
        done
    else
        echo "    No threading issues in stress test"
        PASSED=$((PASSED + 1))
    fi
}

# Function to run MemorySanitizer
test_memory_sanitizer() {
    if [ "$MEMORY_SANITIZER" = false ]; then
        echo "MemorySanitizer not supported, skipping"
        return 0
    fi
    
    echo ""
    echo "=========================================="
    echo "Testing MemorySanitizer (STAT-006)"
    echo "=========================================="
    echo ""
    
    local build_dir="$PROJECT_ROOT/build/sanitizers/memory"
    local engine_path="$build_dir/sice"
    
    if [ ! -x "$engine_path" ]; then
        if ! build_with_sanitizer "memory"; then
            echo "Failed to build with MemorySanitizer"
            return 1
        fi
    fi
    
    echo "Running tests with MemorySanitizer..."
    
    # MemorySanitizer requires special handling
    # It tracks uninitialized memory reads
    echo "  Test 1: Normal operation..."
    local msan_log=$(echo "uci\nisready\nucinewgame\nposition startpos\ngo depth 1\nquit" | \
        timeout 30 "$engine_path" 2>&1)
    
    if echo "$msan_log" | grep -q "ERROR: MemorySanitizer\|Use of uninitialized value"; then
        echo "    Uninitialized memory usage detected!"
        FAILED=$((FAILED + 1))
        
        local errors=$(echo "$msan_log" | grep "ERROR:")
        for error in $errors; do
            log_issue "CRITICAL" "MemorySanitizer: $error"
        done
    else
        echo "    No uninitialized memory usage detected"
        PASSED=$((PASSED + 1))
    fi
}

# Main execution
echo "Sanitizer Support Summary:"
echo "  AddressSanitizer: $ADDRESS_SANITIZER"
echo "  UndefinedBehaviorSanitizer: $UNDEFINED_SANITIZER"
echo "  ThreadSanitizer: $THREAD_SANITIZER"
echo "  MemorySanitizer: $MEMORY_SANITIZER"
echo ""

# Run tests based on availability
test_address_sanitizer
test_undefined_sanitizer
test_thread_sanitizer
test_memory_sanitizer

echo ""
echo "=========================================="
echo "Sanitizer Tests Summary"
echo "=========================================="
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Issues: $ISSUES"
echo ""

if [ $FAILED -eq 0 ] && [ $ISSUES -eq 0 ]; then
    echo -e "${GREEN}Sanitizer Tests - PASSED${NC}"
    exit 0
else
    echo -e "${RED}Sanitizer Tests - FAILED${NC}"
    exit 1
fi
