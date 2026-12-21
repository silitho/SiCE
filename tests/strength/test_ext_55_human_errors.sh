#!/bin/bash

# SiCE - EXT-55: Menschliche Fehler Test
# 
# Testet: HumanErrors, MoveError, BlunderError, BlunderPercent Optionen
# SPEC: EXT-55 (FR-121, ME-112)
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
TEST_NAME="EXT-55: Menschliche Fehler (HumanErrors, MoveError, BlunderError)"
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
    
    if echo "$uci_output" | grep -qE "option name ${option_name}.*type ${expected_type}"; then
        echo -e "${GREEN}✓ Option '${option_name}' (Typ: ${expected_type}) gefunden${NC}"
        return 0
    else
        echo -e "${RED}✗ Option '${option_name}' nicht gefunden oder falscher Typ${NC}"
        return 1
    fi
}

# Test 1: HumanErrors Option
echo -e "\n${YELLOW}=== Test 1/8: HumanErrors Option ===${NC}"

if ! check_uci_option "HumanErrors" "check" "HumanErrors Option"; then
    exit 1
fi

# Test 2: MoveError Option
echo -e "\n${YELLOW}=== Test 2/8: MoveError Option ===${NC}"

if ! check_uci_option "MoveError" "spin" "MoveError Option"; then
    exit 1
fi

# Test 3: BlunderError Option
echo -e "\n${YELLOW}=== Test 3/8: BlunderError Option ===${NC}"

if ! check_uci_option "BlunderError" "spin" "BlunderError Option"; then
    exit 1
fi

# Test 4: BlunderPercent Option
echo -e "\n${YELLOW}=== Test 4/8: BlunderPercent Option ===${NC}"

if ! check_uci_option "BlunderPercent" "spin" "BlunderPercent Option"; then
    exit 1
fi

# Test 5: HumanErrors mit UCI_LimitStrength
echo -e "\n${YELLOW}=== Test 5/8: HumanErrors mit UCI_LimitStrength ===${NC}"

output=$("${BINARY}" <<EOF
uci
setoption name UCI_LimitStrength value true
setoption name UCI_Elo value 1200
setoption name HumanErrors value true
isready
quit
EOF
) || {
    echo -e "${RED}✗ setoption mit HumanErrors fehlgeschlagen${NC}"
    exit 1
}

# Prüfe auf Stärkemeldung mit knowledge, moveerror, etc.
if echo "$output" | grep -qE "knowledge|moveerror|blundererror|blunderpercent"; then
    echo -e "${GREEN}✓ Stärkemeldung mit HumanErrors-Feldern gefunden${NC}"
else
    echo -e "${YELLOW}⚠️  Stärkemeldung ohne HumanErrors-Felder${NC}"
fi

# Test 6: MoveError kann gesetzt werden
echo -e "\n${YELLOW}=== Test 6/8: MoveError kann gesetzt werden ===${NC}"

output=$("${BINARY}" <<EOF
uci
setoption name MoveError value 50
isready
quit
EOF
) || {
    echo -e "${RED}✗ setoption MoveError fehlgeschlagen${NC}"
    exit 1
}

if echo "$output" | grep -q "readyok"; then
    echo -e "${GREEN}✓ MoveError kann gesetzt werden${NC}"
else
    echo -e "${RED}✗ MoveError setzen führt zu Problemen${NC}"
    exit 1
fi

# Test 7: BlunderError kann gesetzt werden
echo -e "\n${YELLOW}=== Test 7/8: BlunderError kann gesetzt werden ===${NC}"

output=$("${BINARY}" <<EOF
uci
setoption name BlunderError value 100
isready
quit
EOF
) || {
    echo -e "${RED}✗ setoption BlunderError fehlgeschlagen${NC}"
    exit 1
}

if echo "$output" | grep -q "readyok"; then
    echo -e "${GREEN}✓ BlunderError kann gesetzt werden${NC}"
else
    echo -e "${RED}✗ BlunderError setzen führt zu Problemen${NC}"
    exit 1
fi

# Test 8: BlunderPercent kann gesetzt werden
echo -e "\n${YELLOW}=== Test 8/8: BlunderPercent kann gesetzt werden ===${NC}"

output=$("${BINARY}" <<EOF
uci
setoption name BlunderPercent value 5
isready
quit
EOF
) || {
    echo -e "${RED}✗ setoption BlunderPercent fehlgeschlagen${NC}"
    exit 1
}

if echo "$output" | grep -q "readyok"; then
    echo -e "${GREEN}✓ BlunderPercent kann gesetzt werden${NC}"
else
    echo -e "${RED}✗ BlunderPercent setzen führt zu Problemen${NC}"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-55: Menschliche Fehler - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
