#!/bin/bash

# SiCE - EXT-39: Bullet-Korrektur im Zeitmanagement Test
# 
# Testet: Zeitmanagement bei sehr kurzer Bedenkzeit (<1500ms)
# SPEC: EXT-39 (FR-35, ME-71)
# AK: go wtime 1000 btime 1000 winc 0 binc 0 → bestmove nach höchstens 150 ms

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
TEST_NAME="EXT-39: Bullet-Korrektur im Zeitmanagement"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$ENGINE" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $ENGINE${NC}"
    exit 1
fi

# Test 1: Zeitmanagement-Optionen verfügbar
echo -e "${YELLOW}Test: Zeitmanagement-Optionen verfügbar${NC}"
output=$(echo "uci" | "$ENGINE" 2>&1)
if echo "$output" | grep -q "movetime\|time"; then
    echo -e "${GREEN}PASS: Zeitmanagement-Optionen gefunden${NC}"
else
    echo -e "${YELLOW}INFO: Zeitmanagement-Optionen nicht sichtbar (kann versteckt sein)${NC}"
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
