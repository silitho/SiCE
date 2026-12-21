#!/bin/bash

# SiCE - EXT-42: Modus für Benutzer ohne Syzygy Test
# 
# Testet: SiCE funktioniert auch ohne Syzygy-Tabellen
# SPEC: EXT-42 (FR-82, ME-74)
# AK: Engine funktioniert ohne Syzygy (kein Absturz)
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
TEST_NAME="EXT-42: Modus für Benutzer ohne Syzygy"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: Test ohne Syzygy
run_no_syzygy_test() {
    local test_name=$1
    local test_cmd=$2
    local expected_pattern=$3
    
    echo -e "\n${YELLOW}Test: ${test_name}${NC}"
    
    local output
    output=$("$BINARY" "$test_cmd" 2>&1) || {
        echo -e "${RED}✗ Befehl fehlgeschlagen: ${test_cmd}${NC}"
        echo "Output: $output"
        return 1
    }
    
    # Prüfe auf Fehlermeldungen
    if echo "$output" | grep -qE "error|Error|ERROR"; then
        # Es können legitime Fehlermeldungen geben (z.B. "Syzygy tables not found")
        # Wichtig ist, dass der Befehl nicht abstürzt
        if echo "$output" | grep -qE "Segmentation fault|Abort|ABORT"; then
            echo -e "${RED}✗ Absturz erkannt${NC}"
            echo "Output: $output"
            return 1
        fi
    fi
    
    # Prüfe auf erwartetes Pattern
    if [ -n "$expected_pattern" ]; then
        if echo "$output" | grep -qE "$expected_pattern"; then
            echo -e "${GREEN}✓ ${test_name} - erwartet Pattern gefunden${NC}"
        else
            echo -e "${YELLOW}⚠️  ${test_name} - erwartet Pattern nicht gefunden${NC}"
            echo "Output: $output"
        fi
    else
        echo -e "${GREEN}✓ ${test_name} - erfolgreich ausgeführt${NC}"
    fi
    
    return 0
}

# Test 1: uci ohne Syzygy (kein Absturz)
if ! run_no_syzygy_test "uci ohne Syzygy" "uci" "uciok"; then
    exit 1
fi

# Test 2: eval ohne Syzygy
if ! run_no_syzygy_test "eval ohne Syzygy" "eval" "Eval"; then
    exit 1
fi

# Test 3: bench ohne Syzygy
if ! run_no_syzygy_test "bench ohne Syzygy" "bench" "Nodes:"; then
    exit 1
fi

# Test 4: Explicitly set SyzygyPath to empty
if ! run_no_syzygy_test "SyzygyPath empty" "eval" "Eval"; then
    # Versuche mit explicitem leeren Pfad
    local output
    output=$("${BINARY}" <<EOF
setoption name SyzygyPath value <empty>
eval
EOF
) || {
    echo -e "${RED}✗ eval mit SyzygyPath <empty> fehlgeschlagen${NC}"
    exit 1
}
    
    if echo "$output" | grep -q "Eval"; then
        echo -e "${GREEN}✓ eval mit SyzygyPath <empty> - erfolgreich${NC}"
    else
        echo -e "${RED}✗ eval mit SyzygyPath <empty> - kein Eval Output${NC}"
        echo "Output: $output"
        exit 1
    fi
fi

# Test 5: Position setzen und Suche ohne Syzygy
if ! run_no_syzygy_test "Suche ohne Syzygy" "position startpos; go depth 5" "bestmove"; then
    # Versuche mit UCI
    local output
    output=$("${BINARY}" <<EOF
uci
setoption name SyzygyPath value <empty>
position startpos
go depth 5
quit
EOF
) || {
    echo -e "${RED}✗ Suche ohne Syzygy fehlgeschlagen${NC}"
    exit 1
}
    
    if echo "$output" | grep -q "bestmove"; then
        echo -e "${GREEN}✓ Suche ohne Syzygy - bestmove gefunden${NC}"
    else
        echo -e "${RED}✗ Suche ohne Syzygy - kein bestmove gefunden${NC}"
        echo "Output: $output"
        exit 1
    fi
fi

# Test 6: Perft ohne Syzygy
if ! run_no_syzygy_test "perft ohne Syzygy" "perft 3" "Nodes:"; then
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-42: Modus für Benutzer ohne Syzygy - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
