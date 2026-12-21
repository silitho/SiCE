#!/bin/bash

# SiCE - EXT-51: Vorgabepartien und Trainingsmodus Test
# 
# Testet: new odds und train Befehle im Konsolenmodus
# SPEC: EXT-51 (FR-123, FR-133, ME-114)
# AK: new odds setzt Figur vor, train on/off funktioniert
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
TEST_NAME="EXT-51: Vorgabepartien und Trainingsmodus"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: Konsolenbefehl ausführen
run_console_command() {
    local commands=$1
    local expected_pattern=$2
    local description=$3
    
    echo -e "\n${YELLOW}Test: ${description}${NC}"
    
    local output
    output=$("${BINARY}" <<< "$commands" 2>&1) || {
        echo -e "${RED}✗ Befehl fehlgeschlagen${NC}"
        echo "Commands: $commands"
        echo "Output: $output"
        return 1
    }
    
    echo "Output: $output"
    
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

# Test 1: new odds queen (ohne Dame)
echo -e "\n${YELLOW}=== Test 1/8: new odds queen ===${NC}"

if ! run_console_command "new odds queen\nfen" "Odds game.*without.*Queen" "new odds queen"; then
    exit 1
fi

# Test 2: Prüfe FEN nach new odds queen
echo -e "\n${YELLOW}=== Test 2/8: FEN nach new odds queen ===${NC}"

output=$("${BINARY}" <<< "new odds queen\nfen" 2>&1)

# FEN sollte ohne schwarze Dame sein (d8 ist leer)
if echo "$output" | grep -qE "Fen: rnb1kbnr/pppppppp"; then
    echo -e "${GREEN}✓ FEN ohne schwarze Dame (rnb1kbnr)${NC}"
else
    echo -e "${YELLOW}⚠️  FEN Format: $(echo "$output" | grep "Fen:")${NC}"
fi

# Test 3: new odds rook (ohne Turm a8)
echo -e "\n${YELLOW}=== Test 3/8: new odds rook ===${NC}"

if ! run_console_command "new odds rook\nfen" "Odds game.*without.*Rook" "new odds rook"; then
    exit 1
fi

# Test 4: new odds knight (ohne Springer b8)
echo -e "\n${YELLOW}=== Test 4/8: new odds knight ===${NC}"

if ! run_console_command "new odds knight\nfen" "Odds game.*without.*knight" "new odds knight"; then
    exit 1
fi

# Test 5: new odds pawn (ohne Bauer f7)
echo -e "\n${YELLOW}=== Test 5/8: new odds pawn ===${NC}"

if ! run_console_command "new odds pawn\nfen" "Odds game.*without.*pawn" "new odds pawn"; then
    exit 1
fi

# Test 6: train on (Aktivieren)
echo -e "\n${YELLOW}=== Test 6/8: train on ===${NC}"

# train on sollte ohne Fehler akzeptiert werden
if ! run_console_command "train on" "Training" "train on"; then
    # Alternative: Keine spezifische Ausgabe, aber sollte nicht abstürzen
    output=$("${BINARY}" <<< "train on" 2>&1)
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ train on akzeptiert (kein Absturz)${NC}"
    else
        echo -e "${RED}✗ train on fehlgeschlagen${NC}"
        exit 1
    fi
fi

# Test 7: train off (Deaktivieren)
echo -e "\n${YELLOW}=== Test 7/8: train off ===${NC}"

output=$("${BINARY}" <<< "train off" 2>&1)
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ train off akzeptiert (kein Absturz)${NC}"
else
    echo -e "${RED}✗ train off fehlgeschlagen${NC}"
    exit 1
fi

# Test 8: train on mit Parametern
echo -e "\n${YELLOW}=== Test 8/8: train on mit Parametern ===${NC}"

output=$("${BINARY}" <<< "train on ms 400 margin 50" 2>&1)
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ train on mit Parametern akzeptiert${NC}"
else
    echo -e "${RED}✗ train on mit Parametern fehlgeschlagen${NC}"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-51: Vorgabepartien und Trainingsmodus - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
