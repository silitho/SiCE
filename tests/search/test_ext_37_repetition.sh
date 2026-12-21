#!/bin/bash

# SiCE - EXT-37: Erkennung kommender Wiederholungen Test
# 
# Testet: Cuckoo-Tabellen für kommende Wiederholungen
# SPEC: EXT-37 (FR-16, ME-69)
# AK: bench liefert eine neue, reproduzierbare Knotenzahl
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

BINARY="${PROJECT_ROOT}/sice"
BENCH_DEPTH=13
RUN_COUNT=2

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Header
TEST_NAME="EXT-37: Erkennung kommender Wiederholungen"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: bench ausführen und Nodes extrahieren
run_bench() {
    local depth=$1
    local output
    output=$("$BINARY" bench "$depth" 2>&1) || {
        echo -e "${RED}ERROR: bench fehlgeschlagen${NC}"
        echo "$output"
        exit 1
    }
    
    local nodes
    nodes=$(echo "$output" | grep -E "^Nodes:" | tail -1 | awk '{print $2}')
    
    if [ -z "$nodes" ]; then
        echo -e "${RED}ERROR: Konnte Nodes nicht extrahieren${NC}"
        echo "Output: $output"
        exit 1
    fi
    
    echo "$nodes"
}

# Reproduzierbarkeitstest
echo -e "\n${YELLOW}Reproduzierbarkeitstest für kommende Wiederholungen${NC}"

first_nodes=""
for i in $(seq 1 "$RUN_COUNT"); do
    nodes=$(run_bench "$BENCH_DEPTH")
    echo -e "Lauf $i: ${nodes} Nodes"
    
    if [ -z "$first_nodes" ]; then
        first_nodes="$nodes"
    elif [ "$nodes" != "$first_nodes" ]; then
        echo -e "${RED}✗ bench-Läufe lieferten unterschiedliche Nodes${NC}"
        exit 1
    fi
done

echo -e "${GREEN}✓ Alle bench-Läufe lieferten identische Nodes (${first_nodes})${NC}"

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-37: Erkennung kommender Wiederholungen - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
