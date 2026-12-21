#!/bin/bash
# 
# SiCE - Profile Tests Runner
# Führt alle Profile-Tests (PRF-09, PRF-10) aus
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Testskripte
TEST_SCRIPTS=(
    "${SCRIPT_DIR}/test_prf_09_missing.sh"
    "${SCRIPT_DIR}/test_prf_10_empty.sh"
)

# Farbcodes
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

# Zähler
TOTAL_SUITES=0
PASSED_SUITES=0
FAILED_SUITES=0

# Header
echo "=============================================="
echo "SiCE Profile Tests Runner"
echo "=============================================="
echo ""

# Jedes Testskript ausführen
for test_script in "${TEST_SCRIPTS[@]}"; do
    if [ ! -f "$test_script" ]; then
        echo -e "${RED}WARNING${NC}: Test script not found: $test_script"
        continue
    fi
    
    TOTAL_SUITES=$((TOTAL_SUITES + 1))
    test_name=$(basename "$test_script" .sh | sed 's/test_//' | tr '_' ' ')
    
    echo "----------------------------------------------"
    echo "Running: $test_name"
    echo "----------------------------------------------"
    
    if bash "$test_script" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ PASS${NC}: $test_name"
        PASSED_SUITES=$((PASSED_SUITES + 1))
    else
        echo -e "${RED}✗ FAIL${NC}: $test_name"
        FAILED_SUITES=$((FAILED_SUITES + 1))
    fi
    echo ""
done

# Zusammenfassung
echo "=============================================="
echo "Profile Tests Summary"
echo "=============================================="
echo "Total Test Suites: $TOTAL_SUITES"
echo -e "${GREEN}Passed: $PASSED_SUITES${NC}"
echo -e "${RED}Failed: $FAILED_SUITES${NC}"
echo "=============================================="

# Exit mit geeignetem Code
if [ $FAILED_SUITES -eq 0 ]; then
    echo -e "${GREEN}✅ ALL PROFILE TESTS PASSED${NC}"
    exit 0
else
    echo -e "${RED}❌ SOME PROFILE TESTS FAILED${NC}"
    exit 1
fi
