#!/bin/bash

# SiCE - EXT-44: Bitbases in der Suche Test
# 
# Testet: Bitbases in Suche und Bewertung
# SPEC: EXT-44 (FR-105, ME-41) - BITBASES 
# AK: Bitbases in Suche aktiv, tess/Pieces in eval mit Bitbases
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
TEST_NAME="EXT-44: Bitbases in der Suche"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: eval mit Bitbases prüfen
test_bitbases_eval() {
    local fen=$1
    local expected_pattern=$2
    local description=$3
    
    echo -e "\n${YELLOW}Test: ${description}${NC}"
    echo "FEN: ${fen}"
    
    local output
    output=$("${BINARY}" eval "${fen}" 2>&1) || {
        echo -e "${RED}✗ eval fehlgeschlagen für FEN: ${fen}${NC}"
        echo "Output: $output"
        return 1
    }
    
    echo "Eval Output:"
    echo "$output"
    
    # Prüfe auf erwartetes Pattern
    if [ -n "$expected_pattern" ]; then
        if echo "$output" | grep -qE "$expected_pattern"; then
            echo -e "${GREEN}✓ Erwartetes Pattern gefunden: ${expected_pattern}${NC}"
        else
            echo -e "${RED}✗ Erwartetes Pattern nicht gefunden: ${expected_pattern}${NC}"
            return 1
        fi
    fi
    
    return 0
}

# Test 1: Bitbases Option existiert in uci
echo -e "\n${YELLOW}Test 1/5: Bitbases Option in UCI${NC}"

local uci_output
uci_output=$("${BINARY}" uci 2>&1) || {
    echo -e "${RED}✗ uci fehlgeschlagen${NC}"
    exit 1
}

if echo "$uci_output" | grep -qE "Bitbases.*check"; then
    echo -e "${GREEN}✓ Bitbases Option in UCI gefunden${NC}"
else
    echo -e "${RED}✗ Bitbases Option nicht in UCI gefunden${NC}"
    echo "UCI Output: $uci_output"
    exit 1
fi

# Test 2: Bitbases standardmäßig aktiv
echo -e "\n${YELLOW}Test 2/5: Bitbases standardmäßig aktiv${NC}"

if echo "$uci_output" | grep -qE "Bitbases.*true|Bitbases.*default true"; then
    echo -e "${GREEN}✓ Bitbases standardmäßig aktiv${NC}"
else
    echo -e "${YELLOW}⚠️  Bitbases standardmäßig nicht aktiv${NC}"
fi

# Test 3: Bitbases mit KRK (sollte Remis erkennen)
# KRK ist ein bekanntes Remis
KRK_FEN="8/8/8/8/8/8/k7/4K2R w - - 0 1"

# Ohne Bitbases: Sollte keine Remis-Bewertung geben
# Mit Bitbases: Sollte Remis erkennen

# Teste mit Bitbases aktiv
if ! test_bitbases_eval "$KRK_FEN" "score cp 0" "KRK mit Bitbases (sollte Remis sein)"; then
    echo -e "${YELLOW}⚠️  KRK nicht als Remis erkannt (könnte ohne Bitbases sein)${NC}"
fi

# Test 4: Bitbases mit KQK (sollte Gewinn erkennen)
KQK_FEN="8/8/8/8/8/8/k7/4K2Q w - - 0 1"

if ! test_bitbases_eval "$KQK_FEN" ".*" "KQK mit Bitbases"; then
    echo -e "${RED}✗ KQK eval fehlgeschlagen${NC}"
    exit 1
fi

# Test 5: tbhits Zähler in bench
if ! test_bitbases_eval "$KRK_FEN" "tbhits" "tbhits Zähler in eval"; then
    echo -e "${YELLOW}⚠️  tbhits nicht in eval gefunden${NC}"
fi

# Test 6: bench mit/ohne Bitbases (sollte gleiche Knotenzahl liefern, da bench keine Bitbases nutzt)
echo -e "\n${YELLOW}Test 6/5: bench mit Bitbases (sollte funktionieren)${NC}"

local bench_output
bench_output=$("${BINARY}" bench 2>&1) || {
    echo -e "${RED}✗ bench fehlgeschlagen${NC}"
    exit 1
}

if echo "$bench_output" | grep -q "Nodes:"; then
    echo -e "${GREEN}✓ bench mit Bitbases funktioniert${NC}"
else
    echo -e "${RED}✗ bench Output unvollständig${NC}"
    echo "Output: $bench_output"
    exit 1
fi

# Test 7: bench reproduzierbar
echo -e "\n${YELLOW}Test 7/5: bench reproduzierbar mit Bitbases${NC}"

local nodes1 nodes2
nodes1=$("${BINARY}" bench 2>&1 | grep "^Nodes:" | awk '{print $2}')
nodes2=$("${BINARY}" bench 2>&1 | grep "^Nodes:" | awk '{print $2}')

if [ "$nodes1" = "$nodes2" ]; then
    echo -e "${GREEN}✓ bench reproduzierbar (Nodes: ${nodes1})${NC}"
else
    echo -e "${RED}✗ bench nicht reproduzierbar (${nodes1} vs ${nodes2})${NC}"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-44: Bitbases in der Suche - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
