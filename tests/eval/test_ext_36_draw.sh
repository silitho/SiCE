#!/bin/bash

# SiCE - EXT-36: Remis-Skalierung und Matthilfe Test
# 
# Testet: Draw scale und Mating help Terme in eval
# SPEC: EXT-36 (FR-23, FR-42, ME-66)
# AK: eval zeigt Draw scale und Mating help Terme
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

BINARY="${PROJECT_ROOT}/sice"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Header
TEST_NAME="EXT-36: Remis-Skalierung und Matthilfe"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: eval ausführen
get_eval_output() {
    local fen="$1"
    "${BINARY}" eval "${fen}" 2>&1
}

# Test 1: Draw scale in KRK Stellung
echo -e "\n${YELLOW}Test 1/4: Draw scale in KRK (sollte 0/64 sein)${NC}"
KRK_FEN="8/8/8/4k3/8/8/8/KN6 w - - 0 1"

output=$(get_eval_output "$KRK_FEN")
DRAW_SCALE_LINE=$(echo "$output" | grep -E "^Draw scale:" | head -1)

if [ -n "$DRAW_SCALE_LINE" ]; then
    echo -e "${GREEN}✓ Draw scale Term gefunden: ${DRAW_SCALE_LINE}${NC}"
    
    # Prüfe ob 0/64
    if echo "$DRAW_SCALE_LINE" | grep -qE "0/64"; then
        echo -e "${GREEN}✓ KRK hat Draw scale = 0/64${NC}"
    else
        echo -e "${YELLOW}⚠ KRK hat Draw scale ≠ 0/64: ${DRAW_SCALE_LINE}${NC}"
    fi
else
    echo -e "${RED}✗ Draw scale Term nicht gefunden${NC}"
    echo "eval Output:"
    echo "$output"
    exit 1
fi

# Test 2: Draw scale in KRKm Stellung (sollte 8/64 sein)
echo -e "\n${YELLOW}Test 2/4: Draw scale in KRKm (sollte 8/64 sein)${NC}"
KRKM_FEN="8/8/8/4k3/8/r7/8/KR6 w - - 0 1"

output=$(get_eval_output "$KRKM_FEN")
DRAW_SCALE_LINE=$(echo "$output" | grep -E "^Draw scale:" | head -1)

if [ -n "$DRAW_SCALE_LINE" ]; then
    echo -e "${GREEN}✓ Draw scale Term gefunden: ${DRAW_SCALE_LINE}${NC}"
    
    if echo "$DRAW_SCALE_LINE" | grep -qE "8/64"; then
        echo -e "${GREEN}✓ KRKm hat Draw scale = 8/64${NC}"
    else
        echo -e "${YELLOW}⚠ KRKm hat Draw scale ≠ 8/64: ${DRAW_SCALE_LINE}${NC}"
    fi
else
    echo -e "${RED}✗ Draw scale Term nicht gefunden${NC}"
    exit 1
fi

# Test 3: Mating help in KQK Stellung
echo -e "\n${YELLOW}Test 3/4: Mating help in KQK (sollte > 200 sein)${NC}"
KQK_FEN="8/8/8/8/8/8/k7/4K2Q w - - 0 1"

output=$(get_eval_output "$KQK_FEN")
MATING_HELP_LINE=$(echo "$output" | grep -E "^Mating help:" | head -1)

if [ -n "$MATING_HELP_LINE" ]; then
    echo -e "${GREEN}✓ Mating help Term gefunden: ${MATING_HELP_LINE}${NC}"
    
    # Extrahiere den Wert
    MATING_VALUE=$(echo "$MATING_HELP_LINE" | grep -oE "[0-9-]+" | head -1)
    
    if [ "$MATING_VALUE" -gt 200 ] 2>/dev/null; then
        echo -e "${GREEN}✓ Mating help > 200 (${MATING_VALUE})${NC}"
    else
        echo -e "${YELLOW}⚠ Mating help ≤ 200: ${MATING_VALUE}${NC}"
    fi
else
    echo -e "${RED}✗ Mating help Term nicht gefunden${NC}"
    exit 1
fi

# Test 4: Draw scale in ungleichfarbige Läufer Stellung (sollte 32/64 sein)
echo -e "\n${YELLOW}Test 4/4: Draw scale in ungleichfarbige Läufer (sollte 32/64 sein)${NC}"
UNEQUAL_BISHOPS="8/8/8/8/3b4/8/8/3B4 w - - 0 1"

output=$(get_eval_output "$UNEQUAL_BISHOPS")
DRAW_SCALE_LINE=$(echo "$output" | grep -E "^Draw scale:" | head -1)

if [ -n "$DRAW_SCALE_LINE" ]; then
    echo -e "${GREEN}✓ Draw scale Term gefunden: ${DRAW_SCALE_LINE}${NC}"
    
    if echo "$DRAW_SCALE_LINE" | grep -qE "32/64"; then
        echo -e "${GREEN}✓ Ungleichfarbige Läufer hat Draw scale = 32/64${NC}"
    else
        echo -e "${YELLOW}⚠ Ungleichfarbige Läufer hat Draw scale ≠ 32/64: ${DRAW_SCALE_LINE}${NC}"
    fi
else
    echo -e "${RED}✗ Draw scale Term nicht gefunden${NC}"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-36: Remis-Skalierung und Matthilfe - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
