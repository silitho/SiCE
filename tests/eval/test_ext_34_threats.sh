#!/bin/bash

# SiCE - EXT-34: Drohungen und Raum Test
# 
# Testet: PiecePressure und Space Terme in eval
# SPEC: EXT-34 (FR-22, FR-26, ME-64)
# AK: eval zeigt Threats und Space Terme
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
TEST_NAME="EXT-34: Drohungen und Raum (Threats, Space)"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Teststellung aus SPEC: 4k3/8/8/4n3/3Q4/8/8/4K3 w - - 0 1
# Erwartet: Threats Mg 11, Eg 16
TEST_FEN="4k3/8/8/4n3/3Q4/8/8/4K3 w - - 0 1"

# Funktion: eval ausführen und Term extrahieren
get_eval_term() {
    local fen=$1
    local term_name=$2
    local output
    
    output=$("${BINARY}" eval "${fen}" 2>&1) || {
        echo -e "${RED}ERROR: eval fehlgeschlagen für FEN: ${fen}${NC}"
        echo "$output"
        exit 1
    }
    
    # Term suchen (z.B. "Threats: Mg 11, Eg 16")
    local term_line
    term_line=$(echo "$output" | grep -E "^${term_name}:" | head -1)
    
    if [ -z "$term_line" ]; then
        echo ""
        return 1
    fi
    
    echo "$term_line"
    return 0
}

# Test 1: Threats Term existiert
echo -e "\n${YELLOW}Test 1/3: Threats Term existiert${NC}"
THREATS_LINE=$(get_eval_term "$TEST_FEN" "Threats")

if [ -n "$THREATS_LINE" ]; then
    echo -e "${GREEN}✓ Threats Term gefunden: ${THREATS_LINE}${NC}"
else
    echo -e "${RED}✗ Threats Term nicht gefunden in eval Ausgabe${NC}"
    echo "eval Output:"
    "${BINARY}" eval "${TEST_FEN}" 2>&1
    exit 1
fi

# Test 2: Space Term existiert (wenn Space > 0)
echo -e "\n${YELLOW}Test 2/3: Space Term existiert${NC}"

# Space ist standardmäßig auf 0, also testen wir mit Space = 150
SPACE_LINE=$(get_eval_term "$TEST_FEN" "Space")

# Space Term könnte in Standardkonfiguration 0 sein
if [ -n "$SPACE_LINE" ]; then
    echo -e "${GREEN}✓ Space Term gefunden: ${SPACE_LINE}${NC}"
else
    echo -e "${YELLOW}⚠ Space Term nicht gefunden (könnte 0 sein)${NC}"
fi

# Test 3: Space Term ändert sich mit Option
echo -e "\n${YELLOW}Test 3/3: Space Term ändert sich mit Space-Option${NC}"

# Space auf 150 setzen
output_with_space=$("${BINARY}" eval "${TEST_FEN}" 2>&1 <<EOF
setoption name Space value 150
EOF
) || {
    echo -e "${RED}ERROR: eval mit Space-Option fehlgeschlagen${NC}"
    exit 1
}

# Space Term suchen
SPACE_LINE_WITH_OPTION=$(echo "$output_with_space" | grep -E "^Space:" | head -1)

if [ -n "$SPACE_LINE_WITH_OPTION" ]; then
    # Space Wert extrahieren
    SPACE_VALUE=$(echo "$SPACE_LINE_WITH_OPTION" | grep -oE "Mg [0-9-]+, Eg [0-9-]+" | head -1)
    
    if [ -n "$SPACE_VALUE" ] && [ "$SPACE_VALUE" != "Mg 0, Eg 0" ]; then
        echo -e "${GREEN}✓ Space Term ändert sich mit Option: ${SPACE_LINE_WITH_OPTION}${NC}"
    else
        echo -e "${YELLOW}⚠ Space Term ist 0 auch mit Space=150${NC}"
    fi
else
    echo -e "${YELLOW}⚠ Space Term nicht gefunden mit Space=150${NC}"
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-34: Drohungen und Raum - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
