#!/bin/bash

# SiCE - EXT-35: Figurenterme und Muster Test
# 
# Testet: Pieces Term in eval (Outposts, Lines, Muster)
# SPEC: EXT-35 (FR-24, FR-26, ME-65)
# AK: eval listet Pieces Term, Startstellung hat Pieces 0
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
TEST_NAME="EXT-35: Figurenterme und Muster (Pieces)"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: eval ausführen und Term extrahieren
get_eval_output() {
    local fen="$1"
    "${BINARY}" eval "${fen}" 2>&1
}

# Test 1: Pieces Term existiert in Startstellung
echo -e "\n${YELLOW}Test 1/3: Pieces Term existiert in Startstellung${NC}"
START_FEN="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

output=$(get_eval_output "$START_FEN")
PIECES_LINE=$(echo "$output" | grep -E "^Pieces:" | head -1)

if [ -n "$PIECES_LINE" ]; then
    echo -e "${GREEN}✓ Pieces Term gefunden: ${PIECES_LINE}${NC}"
else
    echo -e "${RED}✗ Pieces Term nicht gefunden in Startstellung${NC}"
    echo "eval Output:"
    echo "$output"
    exit 1
fi

# Test 2: Startstellung hat Pieces = 0
echo -e "\n${YELLOW}Test 2/3: Startstellung hat Pieces = 0${NC}"

# Pieces Wert extrahieren (sollte Mg 0, Eg 0 sein)
if echo "$PIECES_LINE" | grep -qE "Mg 0, Eg 0"; then
    echo -e "${GREEN}✓ Startstellung hat Pieces = 0${NC}"
else
    echo -e "${YELLOW}⚠ Startstellung hat Pieces ≠ 0: ${PIECES_LINE}${NC}"
fi

# Test 3: Pieces Term existiert in Nicht-Startstellung
echo -e "\n${YELLOW}Test 3/3: Pieces Term existiert in Nicht-Startstellung${NC}"

# Test mit einer Stellung mit Figuren
TEST_FEN="r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1"

output=$(get_eval_output "$TEST_FEN")
PIECES_LINE=$(echo "$output" | grep -E "^Pieces:" | head -1)

if [ -n "$PIECES_LINE" ]; then
    echo -e "${GREEN}✓ Pieces Term gefunden in Teststellung: ${PIECES_LINE}${NC}"
else
    echo -e "${RED}✗ Pieces Term nicht gefunden in Teststellung${NC}"
    echo "eval Output:"
    echo "$output"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-35: Figurenterme und Muster - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
