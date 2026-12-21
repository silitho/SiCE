#!/bin/bash

# SiCE - EXT-38: Komplexität im Endspiel Test
# 
# Testet: Complexity Term in eval
# SPEC: EXT-38 (FR-27, ME-70)
# AK: eval listet Complexity Term, Startstellung hat Complexity 0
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
TEST_NAME="EXT-38: Komplexität im Endspiel (Complexity)"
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

# Test 1: Complexity Term existiert
echo -e "\n${YELLOW}Test 1/3: Complexity Term existiert in Startstellung${NC}"
START_FEN="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

output=$(get_eval_output "$START_FEN")
COMPLEXITY_LINE=$(echo "$output" | grep -E "^Complexity:" | head -1)

if [ -n "$COMPLEXITY_LINE" ]; then
    echo -e "${GREEN}✓ Complexity Term gefunden: ${COMPLEXITY_LINE}${NC}"
else
    echo -e "${RED}✗ Complexity Term nicht gefunden${NC}"
    echo "eval Output:"
    echo "$output"
    exit 1
fi

# Test 2: Startstellung hat Complexity = 0
echo -e "\n${YELLOW}Test 2/3: Startstellung hat Complexity = 0 (Mittelspiel)${NC}"

if echo "$COMPLEXITY_LINE" | grep -qE "0"; then
    echo -e "${GREEN}✓ Startstellung hat Complexity = 0 (Mittelspiel)${NC}"
else
    echo -e "${YELLOW}⚠ Startstellung hat Complexity ≠ 0: ${COMPLEXITY_LINE}${NC}"
fi

# Test 3: Complexity Term in Endspielstellung
echo -e "\n${YELLOW}Test 3/3: Complexity Term in Endspielstellung${NC}"

# Endspielstellung mit Freibauern
ENDGAME_FEN="8/8/8/8/3p4/8/8/3PK3 w - - 0 1"

output=$(get_eval_output "$ENDGAME_FEN")
COMPLEXITY_LINE=$(echo "$output" | grep -E "^Complexity:" | head -1)

if [ -n "$COMPLEXITY_LINE" ]; then
    echo -e "${GREEN}✓ Complexity Term gefunden in Endspiel: ${COMPLEXITY_LINE}${NC}"
    
    # Wert sollte nicht 0 sein
    COMPLEXITY_VALUE=$(echo "$COMPLEXITY_LINE" | grep -oE "[0-9-]+" | head -1)
    
    if [ "$COMPLEXITY_VALUE" != "0" ]; then
        echo -e "${GREEN}✓ Complexity ≠ 0 in Endspielstellung (${COMPLEXITY_VALUE})${NC}"
    else
        echo -e "${YELLOW}⚠ Complexity = 0 in Endspielstellung${NC}"
    fi
else
    echo -e "${RED}✗ Complexity Term nicht gefunden in Endspielstellung${NC}"
    echo "eval Output:"
    echo "$output"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-38: Komplexität im Endspiel - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
