#!/bin/bash
# 
# SiCE - PRF-09 Test Runner
# Führt den PRF-09 Test (Missing Personality File) aus
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Testskript
TEST_SCRIPT="${SCRIPT_DIR}/test_prf_09_missing.sh"

# Überprüfen ob das Testskript existiert
if [ ! -f "$TEST_SCRIPT" ]; then
    echo "ERROR: Test script not found: $TEST_SCRIPT"
    exit 1
fi

# Test ausführen
echo "=============================================="
echo "Running PRF-09 Tests (Missing Personality File)"
echo "=============================================="
echo ""

# Testskript ausführen
if bash "$TEST_SCRIPT"; then
    RESULT=0
else
    RESULT=1
fi

# Ergebnis zurückgeben
exit $RESULT
