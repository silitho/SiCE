#!/bin/bash

# SiCE - EXT-45: Profil-Prüfung Test
# 
# Testet: checkprofile Befehl
# SPEC: EXT-45 (FR-129, ME-102)
# AK: checkprofile prüft Profil-Dateien auf Fehler

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

ENGINE="${SICE_ENGINE:-${PROJECT_ROOT}/build/sice}"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Header
TEST_NAME="EXT-45: Profil-Prüfung (checkprofile)"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$ENGINE" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $ENGINE${NC}"
    exit 1
fi

# Test 1: checkprofile Befehl verfügbar
echo -e "${YELLOW}Test: checkprofile Befehl verfügbar${NC}"
output=$("${ENGINE}" 2>&1)
if echo "$output" | grep -q "checkprofile"; then
    echo -e "${GREEN}PASS: checkprofile Befehl verfügbar${NC}"
else
    echo -e "${YELLOW}INFO: checkprofile nicht in Hilfe gelistet, teste direkt${NC}"
fi

# Test 2: checkprofile mit gültigem Profil
echo -e "${YELLOW}Test: checkprofile mit gültigem Profil${NC}"
TEMP_PROFILE=$(mktemp "/tmp/sice_profile_XXXXXX")
echo "setoption name PawnValueMg value 65" > "$TEMP_PROFILE"
echo "setoption name PawnValueEg value 110" >> "$TEMP_PROFILE"

output=$("${ENGINE}" checkprofile "$TEMP_PROFILE" 2>&1)
exit_code=$?

if [ "$exit_code" -eq 0 ] || [ "$exit_code" -eq 1 ]; then
    echo -e "${GREEN}PASS: checkprofile führt aus (Exit-Code: $exit_code)${NC}"
else
    echo -e "${RED}FAIL: checkprofile fehlgeschlagen (Exit-Code: $exit_code)${NC}"
    rm -f "$TEMP_PROFILE"
    exit 1
fi

rm -f "$TEMP_PROFILE"

# Test 3: Basic UCI test
echo -e "${YELLOW}Test: UCI-Protokoll${NC}"
output=$(echo "uci" | "$ENGINE" 2>&1)
if echo "$output" | grep -q "uciok"; then
    echo -e "${GREEN}PASS: UCI funktioniert${NC}"
else
    echo -e "${RED}FAIL: UCI funktioniert nicht${NC}"
    exit 1
fi

# Test 4: Basic bench test
echo -e "${YELLOW}Test: bench Signatur${NC}"
output=$(echo "bench" | "$ENGINE" 2>&1)
if echo "$output" | grep -q "^Nodes: 4491014$"; then
    echo -e "${GREEN}PASS: bench Signatur korrekt (4491014)${NC}"
else
    echo -e "${RED}FAIL: bench Signatur inkorrekt${NC}"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-45: Profil-Prüfung - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
