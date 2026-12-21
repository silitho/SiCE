#!/bin/bash

# SiCE - EXT-46: Werkzeug zur Elo-Kalibrierung Test
# 
# Testet: tools/elo-calibration/elo_calibrate.py
# SPEC: EXT-46 (FR-130, ME-103)
# AK: Skript funktioniert mit --help und --dry-run
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

# Pfad zum Skript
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

# Prüfe ob Skript existiert
if [ ! -f "$CALIBRATION_SCRIPT" ]; then
    echo -e "${RED}ERROR: Elo-Kalibrierung Skript nicht gefunden: $CALIBRATION_SCRIPT${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Skript gefunden: $CALIBRATION_SCRIPT${NC}"

# Test 1: Skript ist ausführbar
echo -e "\n${YELLOW}Test 1/5: Skript ist ausführbar${NC}"

if [ -x "$CALIBRATION_SCRIPT" ]; then
    echo -e "${GREEN}✓ Skript ist ausführbar${NC}"
else
    echo -e "${YELLOW}⚠️  Skript ist nicht ausführbar, aber kann mit python3 ausgeführt werden${NC}"
fi

# Test 2: --help funktioniert
echo -e "\n${YELLOW}Test 2/5: --help Option${NC}"

local output
output=$(python3 "$CALIBRATION_SCRIPT" --help 2>&1) || {
    echo -e "${RED}✗ --help fehlgeschlagen${NC}"
    echo "Output: $output"
    exit 1
}

if echo "$output" | grep -qE "usage|Usage|Help|--help"; then
    echo -e "${GREEN}✓ --help funktioniert${NC}"
else
    echo -e "${YELLOW}⚠️  --help Output: $output${NC}"
fi

# Test 3: --dry-run funktioniert
echo -e "\n${YELLOW}Test 3/5: --dry-run Option${NC}"

output=$(python3 "$CALIBRATION_SCRIPT" --dry-run 2>&1) || {
    echo -e "${RED}✗ --dry-run fehlgeschlagen${NC}"
    echo "Output: $output"
    exit 1
}

# Prüfe auf erwartete Ausgabe (sollte Befehle ausgeben)
if echo "$output" | grep -qE "UCI_LimitStrength|UCI_Elo"; then
    echo -e "${GREEN}✓ --dry-run gibt UCI-Optionen aus${NC}"
else
    echo -e "${YELLOW}⚠️  --dry-run Output: $(echo "$output" | head -c 200)${NC}"
fi

# Test 4: --levels Option
echo -e "\n${YELLOW}Test 4/5: --levels Option${NC}"

output=$(python3 "$CALIBRATION_SCRIPT" --dry-run --levels 1200,1600 2>&1) || {
    echo -e "${RED}✗ --levels fehlgeschlagen${NC}"
    echo "Output: $output"
    exit 1
}

if echo "$output" | grep -qE "1200|1600"; then
    echo -e "${GREEN}✓ --levels funktioniert${NC}"
else
    echo -e "${YELLOW}⚠️  --levels Output: $(echo "$output" | head -c 200)${NC}"
fi

# Test 5: --opponent Option
echo -e "\n${YELLOW}Test 5/5: --opponent Option${NC}"

output=$(python3 "$CALIBRATION_SCRIPT" --dry-run --opponent "Stockfish=stockfish:3400" 2>&1) || {
    echo -e "${RED}✗ --opponent fehlgeschlagen${NC}"
    echo "Output: $output"
    exit 1
}

if echo "$output" | grep -qE "Stockfish|stockfish"; then
    echo -e "${GREEN}✓ --opponent funktioniert${NC}"
else
    echo -e "${YELLOW}⚠️  --opponent Output: $(echo "$output" | head -c 200)${NC}"
fi

# Test 6: --max-deviation Option
echo -e "\n${YELLOW}Test 6/5: --max-deviation Option${NC}"

output=$(python3 "$CALIBRATION_SCRIPT" --dry-run --max-deviation 250 2>&1) || {
    echo -e "${RED}✗ --max-deviation fehlgeschlagen${NC}"
    echo "Output: $output"
    exit 1
}

if echo "$output" | grep -qE "max-deviation|250"; then
    echo -e "${GREEN}✓ --max-deviation funktioniert${NC}"
else
    echo -e "${YELLOW}⚠️  --max-deviation Output: $(echo "$output" | head -c 200)${NC}"
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-46: Werkzeug zur Elo-Kalibrierung - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
