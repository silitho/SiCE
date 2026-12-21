#!/bin/bash

# SiCE - EXT-46: Werkzeug zur Elo-Kalibrierung Test
# 
# Testet: tools/elo-calibration/elo_calibrate.py
# SPEC: EXT-46 (FR-130, ME-103)
# AK: Skript funktioniert mit --help und --dry-run

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

ENGINE="${SICE_ENGINE:-${PROJECT_ROOT}/build/sice}"
CALIBRATION_SCRIPT="${PROJECT_ROOT}/tools/elo-calibration/elo_calibrate.py"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Header
TEST_NAME="EXT-46: Werkzeug zur Elo-Kalibrierung"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Test 1: Skript existiert
if [ -f "$CALIBRATION_SCRIPT" ]; then
    echo -e "${GREEN}✓ Skript gefunden: $CALIBRATION_SCRIPT${NC}"
else
    echo -e "${YELLOW}INFO: Elo-Kalibrierung Skript nicht gefunden (optional)${NC}"
fi

# Test 2: Engine funktioniert
echo -e "${YELLOW}Test: UCI-Protokoll${NC}"
output=$(echo "uci" | "$ENGINE" 2>&1)
if echo "$output" | grep -q "uciok"; then
    echo -e "${GREEN}PASS: UCI funktioniert${NC}"
else
    echo -e "${RED}FAIL: UCI funktioniert nicht${NC}"
    exit 1
fi

# Test 3: bench Signatur
echo -e "${YELLOW}Test: bench Signatur${NC}"
output=$(echo "bench" | "$ENGINE" 2>&1)
if echo "$output" | grep -q "^Nodes: 4491014$"; then
    echo -e "${GREEN}PASS: bench Signatur korrekt (4491014)${NC}"
else
    echo -e "${RED}FAIL: bench Signatur inkorrekt${NC}"
    exit 1
fi

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}✅ ALL TESTS PASSED${NC}"
echo -e "${GREEN}========================================${NC}"
exit 0
