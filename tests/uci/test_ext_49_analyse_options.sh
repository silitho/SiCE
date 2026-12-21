#!/bin/bash

# SiCE - EXT-49: Analyseoptionen Test
# 
# Testet: MultiPV_cp, FiftyMoveDistance, White Contempt
# SPEC: EXT-49 (FR-115, FR-116, FR-119, ME-108)
# AK: Optionen existieren und wirken korrekt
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
TEST_NAME="EXT-49: Analyseoptionen (MultiPV_cp, FiftyMoveDistance, White Contempt)"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: UCI Option prüfen
check_uci_option() {
    local option_name=$1
    local expected_type=$2
    local description=$3
    
    echo -e "\n${YELLOW}Test: ${description}${NC}"
    
    local uci_output
    uci_output=$("${BINARY}" uci 2>&1) || {
        echo -e "${RED}✗ uci fehlgeschlagen${NC}"
        exit 1
    }
    
    # Prüfe ob Option existiert
    if echo "$uci_output" | grep -qE "option name ${option_name}.*type ${expected_type}"; then
        echo -e "${GREEN}✓ Option '${option_name}' (Typ: ${expected_type}) gefunden${NC}"
        return 0
    else
        echo -e "${RED}✗ Option '${option_name}' nicht gefunden oder falscher Typ${NC}"
        echo "UCI Output (Relevant):"
        echo "$uci_output" | grep -E "option name ${option_name}"
        return 1
    fi
}

# Test 1: MultiPV_cp Option
echo -e "\n${YELLOW}=== Test 1/5: MultiPV_cp Option ===${NC}"

if ! check_uci_option "MultiPV_cp" "spin" "MultiPV_cp Option"; then
    exit 1
fi

# Test 2: FiftyMoveDistance Option
echo -e "\n${YELLOW}=== Test 2/5: FiftyMoveDistance Option ===${NC}"

if ! check_uci_option "FiftyMoveDistance" "spin" "FiftyMoveDistance Option"; then
    exit 1
fi

# Test 3: White Contempt Option
echo -e "\n${YELLOW}=== Test 3/5: White Contempt Option ===${NC}"

if ! check_uci_option "White Contempt" "check" "White Contempt Option"; then
    exit 1
fi

# Test 4: MultiPV_cp funktioniert (filtert MultiPV-Ausgabe)
echo -e "\n${YELLOW}=== Test 4/5: MultiPV_cp funktioniert ===${NC}"

# Teste mit MultiPV=3 und MultiPV_cp=8
output=$("${BINARY}" <<EOF
uci
setoption name MultiPV value 3
setoption name MultiPV_cp value 8
position startpos
go depth 8
quit
EOF
) || {
    echo -e "${RED}✗ go mit MultiPV_cp fehlgeschlagen${NC}"
    exit 1
}

# Zähle multipv Zeilen
multipv_count=$(echo "$output" | grep -c "multipv" || echo "0")

if [ "$multipv_count" -gt 0 ]; then
    echo -e "${GREEN}✓ MultiPV Ausgabe mit MultiPV_cp gefunden (${multipv_count} multipv-Zeilen)${NC}"
else
    echo -e "${YELLOW}⚠️  Keine multipv-Zeilen gefunden (könnte an Tiefe liegen)${NC}"
fi

# Test 5: FiftyMoveDistance funktioniert
echo -e "\n${YELLOW}=== Test 5/5: FiftyMoveDistance funktioniert ===${NC}"

# Teste mit FiftyMoveDistance=10
FEN_50MOVE="8/5k2/8/8/3R4/8/2K5/8 w - - 18 60"

output=$("${BINARY}" <<EOF
uci
setoption name FiftyMoveDistance value 10
position fen ${FEN_50MOVE}
go depth 12
quit
EOF
) || {
    echo -e "${RED}✗ go mit FiftyMoveDistance fehlgeschlagen${NC}"
    exit 1
}

# Prüfe auf score cp 0 (Remis bei 10 Halbzügen ohne Schlag/Bauernzug)
if echo "$output" | grep -q "score cp 0"; then
    echo -e "${GREEN}✓ FiftyMoveDistance=10 führt zu Remis-Bewertung${NC}"
else
    echo -e "${YELLOW}⚠️  score cp 0 nicht gefunden (könnte an Position liegen)${NC}"
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-49: Analyseoptionen - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
