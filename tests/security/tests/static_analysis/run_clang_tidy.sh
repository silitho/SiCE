#!/bin/bash

# Test: STAT-001 - Clang-Tidy Static Analysis
# Standard: CERT C++, CWE various
# Description: Runs Clang-Tidy static analysis on SiCE source code
# Priority: CRITICAL

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Korrigierter Pfad: von tests/security/tests/static_analysis zu Projekt-Root
# /Users/michael_erdmann/Projekte/SiCE/tests/security/tests/static_analysis
# ../.. -> /Users/michael_erdmann/Projekte/SiCE/tests/security
# ../../.. -> /Users/michael_erdmann/Projekte/SiCE
PROJECT_ROOT="${1:-$(dirname "$SCRIPT_DIR")/../../..}"
ENGINE_PATH="${2:-}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASSED=0
FAILED=0
ISSUES=0

echo "Test: Clang-Tidy Static Analysis (STAT-001)"
echo "Standard: CERT C++, CWE various"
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
echo "Starting Clang-Tidy Analysis"
echo "=========================================="
echo ""

# Check if clang-tidy is available
if ! command -v clang-tidy &>/dev/null; then
    echo -e "${YELLOW}[WARN] clang-tidy not found, skipping analysis${NC}"
    log_issue "LOW" "clang-tidy not installed"
    PASSED=$((PASSED + 1))  # Not a failure if tool is not available
    
    echo ""
    echo "To install clang-tidy:"
    echo "  Ubuntu/Debian: sudo apt-get install clang-tidy"
    echo "  macOS: brew install llvm (includes clang-tidy)"
    echo "  Or download from: https://clang.llvm.org/"
    echo ""
    
    echo "=========================================="
    echo "Clang-Tidy Analysis Summary"
    echo "=========================================="
    echo "Passed: $PASSED"
    echo "Failed: $FAILED"
    echo "Issues: $ISSUES"
    echo ""
    
    if [ $ISSUES -eq 0 ]; then
        echo -e "${GREEN}STAT-001: Clang-Tidy Analysis - SKIPPED (tool not available)${NC}"
        exit 0
    else
        echo -e "${RED}STAT-001: Clang-Tidy Analysis - ISSUES FOUND${NC}"
        exit 1
    fi
fi

# Check if compile_commands.json exists
COMPILE_COMMANDS="$PROJECT_ROOT/build/compile_commands.json"
if [ ! -f "$COMPILE_COMMANDS" ]; then
    echo "No compile_commands.json found, trying to build with CMake..."
    
    cd "$PROJECT_ROOT"
    if [ -f "CMakeLists.txt" ]; then
        if cmake -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_EXPORT_COMPILE_COMMANDS=ON 2>&1 | grep -q "Build files have been written"; then
            COMPILE_COMMANDS="$PROJECT_ROOT/build/compile_commands.json"
            echo "Created compile_commands.json"
        else
            echo -e "${YELLOW}[WARN] Could not create compile_commands.json${NC}"
            COMPILE_COMMANDS=""
        fi
    fi
fi

# Get source files
SRC_DIR="$PROJECT_ROOT/src"
INCLUDE_DIR="$PROJECT_ROOT/include"
CHESS_LIB_DIR="$PROJECT_ROOT/include/chess-library"

if [ ! -d "$SRC_DIR" ]; then
    echo -e "${RED}[ERROR] Source directory not found: $SRC_DIR${NC}"
    FAILED=$((FAILED + 1))
    exit 1
fi

# Collect C++ files
cpp_files=()
for dir in "$SRC_DIR" "$INCLUDE_DIR" "$CHESS_LIB_DIR"; do
    if [ -d "$dir" ]; then
        while IFS= read -r -d '' file; do
            # Skip chess-library for now (external code)
            if [[ "$file" != *"chess-library"* ]]; then
                cpp_files+=("$file")
            fi
        done < <(find "$dir" -name "*.cpp" -print0 2>/dev/null)
    fi
done

if [ ${#cpp_files[@]} -eq 0 ]; then
    echo -e "${RED}[ERROR] No C++ files found${NC}"
    FAILED=$((FAILED + 1))
    exit 1
fi

echo "Found ${#cpp_files[@]} C++ files to analyze"
echo ""

# Clang-Tidy checks configuration
# These are the checks we want to enable for security
SECURITY_CHECKS=(
    # Memory safety
    "bounds-*"
    "clang-analyzer-security.*"
    "clang-analyzer-cplusplus.*"
    
    # Input validation
    "bugprone-*"
    
    # Type safety
    "type-*"
    
    # Modern C++
    "modernize-*"
    
    # Performance (can indicate unsafe patterns)
    "performance-*"
    
    # Readability (indirectly related to security)
    "readability-*"
    
    # Misc
    "misc-*"
)

# Build checks argument
CHECKS_ARG=""
for check in "${SECURITY_CHECKS[@]}"; do
    CHECKS_ARG+="${check},"
done
# Remove trailing comma
CHECKS_ARG="${CHECKS_ARG%,}"

# Also include CERT C++ rules if available
CERT_CHECKS="cert-*"

# Run clang-tidy
TIDY_LOG="$SCRIPT_DIR/../../results/clang-tidy-report.txt"
mkdir -p "$(dirname "$TIDY_LOG")"

echo "Running clang-tidy with security checks..."
echo "Checks: $CHECKS_ARG"
echo ""

# Run clang-tidy on each file
total_issues=0
critical_issues=0
high_issues=0
medium_issues=0
low_issues=0

for file in "${cpp_files[@]}"; do
    echo "Analyzing: $file"
    
    # Run clang-tidy
    if [ -n "$COMPILE_COMMANDS" ] && [ -f "$COMPILE_COMMANDS" ]; then
        # Use compile_commands.json for accurate analysis
        if clang-tidy -p "$(dirname "$COMPILE_COMMANDS")" "$file" \
            --checks="$CHECKS_ARG" \
            --warnings-as-errors="bounds-*,clang-analyzer-security.*" \
            --format-style=none \
            --quiet 2>&1 | tee -a "$TIDY_LOG"; then
            
            echo "  No issues found"
        else
            echo "  Issues found"
            FAILED=$((FAILED + 1))
        fi
    else
        # Fallback: run without compile_commands.json
        if clang-tidy "$file" \
            --checks="$CHECKS_ARG" \
            --warnings-as-errors="bounds-*,clang-analyzer-security.*" \
            --format-style=none \
            --quiet 2>&1 | tee -a "$TIDY_LOG"; then
            
            echo "  No issues found"
        else
            echo "  Issues found"
            FAILED=$((FAILED + 1))
        fi
    fi
done

# Count issues by severity
echo ""
echo "Analyzing results..."

if [ -f "$TIDY_LOG" ]; then
    # Count total issues
    total_issues=$(grep -c "warning:" "$TIDY_LOG" 2>/dev/null || echo "0")
    
    # Count by severity (clang-tidy uses warning/error)
    # We'll categorize based on check name
    critical_issues=$(grep -c "clang-analyzer-security\|bounds-" "$TIDY_LOG" 2>/dev/null || echo "0")
    high_issues=$(grep -c "bugprone-" "$TIDY_LOG" 2>/dev/null || echo "0")
    medium_issues=$(grep -c "type-\|modernize-" "$TIDY_LOG" 2>/dev/null || echo "0")
    
    # Remaining are low
    low_issues=$((total_issues - critical_issues - high_issues - medium_issues))
    if [ $low_issues -lt 0 ]; then
        low_issues=0
    fi
    
    echo "Total issues found: $total_issues"
    echo "  Critical: $critical_issues"
    echo "  High: $high_issues"
    echo "  Medium: $medium_issues"
    echo "  Low: $low_issues"
    
    # Record issues
    if [ $critical_issues -gt 0 ]; then
        log_issue "CRITICAL" "$critical_issues critical issues found by clang-tidy"
        ISSUES=$((ISSUES + critical_issues))
    fi
    
    if [ $high_issues -gt 0 ]; then
        log_issue "HIGH" "$high_issues high severity issues found by clang-tidy"
        ISSUES=$((ISSUES + high_issues))
    fi
    
    if [ $medium_issues -gt 0 ]; then
        log_issue "MEDIUM" "$medium_issues medium severity issues found by clang-tidy"
        ISSUES=$((ISSUES + medium_issues))
    fi
    
    if [ $low_issues -gt 0 ]; then
        log_issue "LOW" "$low_issues low severity issues found by clang-tidy"
        ISSUES=$((ISSUES + low_issues))
    fi
fi

# Check specific CERT C++ rules
PASSED=$((PASSED + 1))  # For running the analysis

if [ $total_issues -gt 0 ]; then
    FAILED=$((FAILED + 1))
else
    echo "  No clang-tidy issues found!"
fi

echo ""
echo "=========================================="
echo "Clang-Tidy Analysis Summary"
echo "=========================================="
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Issues: $ISSUES"
echo ""
echo "Report saved to: $TIDY_LOG"
echo ""

if [ $FAILED -eq 0 ] && [ $ISSUES -eq 0 ]; then
    echo -e "${GREEN}STAT-001: Clang-Tidy Analysis - PASSED${NC}"
    exit 0
else
    echo -e "${RED}STAT-001: Clang-Tidy Analysis - FAILED${NC}"
    exit 1
fi
