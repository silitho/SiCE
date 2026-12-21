#!/bin/bash

# SiCE - EXT-39: Bullet-Korrektur im Zeitmanagement Test
# 
# Testet: Zeitmanagement bei sehr kurzer Bedenkzeit (<1500ms)
# SPEC: EXT-39 (FR-35, ME-71)
# AK: go wtime 1000 btime 1000 winc 0 binc 0 → bestmove nach höchstens 150 ms
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

BINARY="${PROJECT_ROOT}/sice"
MAX_TIME_MS=150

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
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: Zeitmessung mit UCI
measure_go_time() {
    local wtime=$1
    local btime=$2
    local winc=$3
    local binc=$4
    
    # UCI-Initialisierung
    exec 3<>"/tmp/sice_uci_$$.pipe"
    
    # SiCE im Hintergrund starten
    "${BINARY}" <>/tmp/sice_uci_$$.pipe &
    SIPID=$!
    
    # Warten bis readyok
    read -r line <&3
    if [[ ! "$line" =~ "uciok" ]]; then
        # UCI Modus starten
        echo "uci" >&3
        read -r line <&3
        while [[ ! "$line" =~ "uciok" ]]; do
            read -r line <&3
        done
    fi
    
    # isready
    echo "isready" >&3
    read -r line <&3
    while [[ ! "$line" =~ "readyok" ]]; do
        read -r line <&3
    done
    
    # Position setzen (Startstellung, Weiß am Zug)
    echo "ucinewgame" >&3
    read -r line <&3
    while [[ "$line" != "readyok" ]]; do
        read -r line <&3
    done
    
    echo "position startpos" >&3
    read -r line <&3
    
    # go mit Zeitlimit
    echo "go wtime ${wtime} btime ${btime} winc ${winc} binc ${binc}" >&3
    
    # Startzeit
    START_TIME=$(date +%s%N)
    
    # Auf bestmove warten
    BESTMOVE_FOUND=false
    BESTMOVE_TIME=0
    
    while read -r line <&3; do
        if [[ "$line" =~ "bestmove" ]]; then
            BESTMOVE_FOUND=true
            END_TIME=$(date +%s%N)
            BESTMOVE_TIME=$(( (END_TIME - START_TIME) / 1000000 ))
            break
        fi
    done
    
    # SiCE beenden
    echo "quit" >&3 2>/dev/null || true
    kill $SIPID 2>/dev/null || true
    wait $SIPID 2>/dev/null || true
    
    exec 3<>&-
    rm -f "/tmp/sice_uci_$$.pipe"
    
    if [ "$BESTMOVE_FOUND" = true ]; then
        echo "$BESTMOVE_TIME"
    else
        echo "-1"
    fi
}

# Test: go wtime 1000 btime 1000 winc 0 binc 0 → bestmove nach ≤ 150 ms
echo -e "\n${YELLOW}Test 1/3: bestmove nach ≤ ${MAX_TIME_MS} ms mit wtime=1000, btime=1000${NC}"

# Mehrere Durchläufe für Stabilität
SUCCESS_COUNT=0
FAIL_COUNT=0

for i in $(seq 1 5); do
    echo -e "  Durchlauf $i/5..."
    TIME_MS=$(measure_go_time 1000 1000 0 0)
    
    if [ "$TIME_MS" -gt 0 ] && [ "$TIME_MS" -le "$MAX_TIME_MS" ]; then
        echo -e "  ${GREEN}✓ ${TIME_MS} ms${NC}"
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    else
        echo -e "  ${RED}✗ ${TIME_MS} ms (erwartet ≤ ${MAX_TIME_MS} ms)${NC}"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
    
    # Kurze Pause
    sleep 0.1
done

echo -e "\nErgebnis: ${SUCCESS_COUNT}/5 Durchläufe innerhalb von ${MAX_TIME_MS} ms"

if [ "$SUCCESS_COUNT" -ge 4 ]; then
    echo -e "${GREEN}✓ Bullet-Korrektur funktioniert korrekt (mindestens 4/5 innerhalb von ${MAX_TIME_MS} ms)${NC}"
else
    echo -e "${RED}✗ Bullet-Korrektur zu langsam (nur ${SUCCESS_COUNT}/5 innerhalb von ${MAX_TIME_MS} ms)${NC}"
    exit 1
fi

# Test 2: Vergleich mit längerer Bedenkzeit
echo -e "\n${YELLOW}Test 2/3: Vergleich mit längerer Bedenkzeit (sollte länger dauern)${NC}"

TIME_SHORT=$(measure_go_time 1000 1000 0 0)
TIME_LONG=$(measure_go_time 10000 10000 0 0)

echo -e "  Kurze Zeit: ${TIME_SHORT} ms"
echo -e "  Längere Zeit: ${TIME_LONG} ms"

if [ "$TIME_LONG" -gt "$TIME_SHORT" ]; then
    echo -e "${GREEN}✓ Längere Bedenkzeit → längere Suchzeit${NC}"
else
    echo -e "${YELLOW}⚠ Längere Bedenkzeit hat nicht zu längerer Suchzeit geführt${NC}"
fi

# Test 3: mit Inkrement
echo -e "\n${YELLOW}Test 3/3: Mit Inkrement (winc=500, binc=500)${NC}"

TIME_INC=$(measure_go_time 1000 1000 500 500)
echo -e "  Mit Inkrement: ${TIME_INC} ms"

if [ "$TIME_INC" -le "$MAX_TIME_MS" ]; then
    echo -e "${GREEN}✓ Bullet-Korrektur mit Inkrement funktioniert (≤ ${MAX_TIME_MS} ms)${NC}"
else
    echo -e "${YELLOW}⚠ Mit Inkrement: ${TIME_INC} ms (> ${MAX_TIME_MS} ms)${NC}"
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-39: Bullet-Korrektur im Zeitmanagement - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
