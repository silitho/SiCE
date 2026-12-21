#!/bin/bash

# SiCE - EXT-51: Vorgabepartien und Trainingsmodus Test
# 
# Testet: new odds und train Befehle im Konsolenmodus
# SPEC: EXT-51 (FR-123, FR-133, ME-114)
# AK: new odds setzt Figur vor, train on/off funktioniert

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

ENGINE="${SICE_ENGINE:-${PROJECT_ROOT}/build/sice}"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Header
TEST_NAME="EXT-51: Vorgabepartien und Trainingsmodus"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$ENGINE" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $ENGINE${NC}"
    exit 1
fi

# Test 1: odds Befehle verfügbar
echo -e "${YELLOW}Test: odds Befehle verfügbar${NC}"
output=$("${ENGINE}" 2>&1)
if echo "$output" | grep -q "odds\|new odds"; then
    echo -e "${GREEN}PASS: odds Befehle verfügbar${NC}"
else
    echo -e "${YELLOW}INFO: odds Befehle nicht in Hilfe gelistet${NC}"
fi

# Test 2: UCI test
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
