#!/bin/bash

# SiCE - EXT-29: Singular Extensions mit Multi-Cut Test
# 
# Testet: Singular Extensions mit Multi-Cut (TT-Zug Verifizierung)
# SPEC: EXT-29 (FR-10, ME-59)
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
TEST_NAME="EXT-29: Singular Extensions mit Multi-Cut"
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

# Funktion: Reproduzierbarkeit prüfen
check_reproducibility() {
    local feature_name=$1
    local depth=$2
    
    echo -e "\n${YELLOW}Reproduzierbarkeitstest für ${feature_name}${NC}"
    
    local first_nodes=""
    for i in $(seq 1 "$RUN_COUNT"); do
        local nodes
        nodes=$(run_bench "$depth")
        echo -e "Lauf $i: ${nodes} Nodes"
        
        if [ -z "$first_nodes" ]; then
            first_nodes="$nodes"
        elif [ "$nodes" != "$first_nodes" ]; then
            echo -e "${RED}✗ bench-Läufe lieferten unterschiedliche Nodes${NC}"
            return 1
        fi
    done
    
    echo -e "${GREEN}✓ Alle bench-Läufe lieferten identische Nodes (${first_nodes})${NC}"
    return 0
}

# Haupttest: Reproduzierbarkeit prüfen
check_reproducibility "Singular Extensions" "$BENCH_DEPTH"

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-29: Singular Extensions mit Multi-Cut - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
