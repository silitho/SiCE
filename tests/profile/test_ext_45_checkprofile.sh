#!/bin/bash

# SiCE - EXT-45: Profil-Prüfung Test
# 
# Testet: checkprofile Befehl
# SPEC: EXT-45 (FR-129, ME-102)
# AK: checkprofile prüft Profil-Dateien auf Fehler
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
TEST_NAME="EXT-45: Profil-Prüfung (checkprofile)"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binary existiert
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

# Funktion: checkprofile ausführen
run_checkprofile() {
    local profile_file=$1
    local expected_exit_code=$2
    local description=$3
    
    echo -e "\n${YELLOW}Test: ${description}${NC}"
    echo "Profil: ${profile_file}"
    
    # Temporäre Datei erstellen
    local temp_profile=$(mktemp "/tmp/sice_profile_XXXXXX")
    cp "$profile_file" "$temp_profile"
    
    # checkprofile ausführen
    local output
    output=$("${BINARY}" checkprofile "$temp_profile" 2>&1)
    local exit_code=$?
    
    echo "Output: $output"
    echo "Exit-Code: $exit_code"
    
    if [ "$exit_code" -eq "$expected_exit_code" ]; then
        echo -e "${GREEN}✓ Exit-Code ${exit_code} wie erwartet${NC}"
    else
        echo -e "${RED}✗ Exit-Code ${exit_code}, erwartet ${expected_exit_code}${NC}"
        rm -f "$temp_profile"
        return 1
    fi
    
    rm -f "$temp_profile"
    return 0
}

# Funktion: Temporäre Profil-Datei erstellen
create_profile_file() {
    local content=$1
    local file=$(mktemp "/tmp/sice_profile_XXXXXX")
    echo "$content" > "$file"
    echo "$file"
}

# Test 1: Gültiges Profil ohne Probleme
echo -e "\n${YELLOW}=== Test 1/5: Gültiges Profil ===${NC}"

VALID_PROFILE=$(create_profile_file "setoption name PawnValueMg value 65
setoption name PawnValueEg value 110
setoption name Contempt value 0")

if ! run_checkprofile "$VALID_PROFILE" 0 "Gültiges Profil"; then
    exit 1
fi

# Prüfe auf "no problems" Meldung
if echo "$output" | grep -q "no problems"; then
    echo -e "${GREEN}✓ 'no problems' Meldung gefunden${NC}"
else
    echo -e "${YELLOW}⚠️  'no problems' Meldung nicht gefunden${NC}"
fi

# Test 2: Profil mit unbekannter Option
echo -e "\n${YELLOW}=== Test 2/5: Profil mit unbekannter Option ===${NC}"

UNKNOWN_OPTION_PROFILE=$(create_profile_file "setoption name UnknownOption value 100
setoption name PawnValueMg value 65")

if ! run_checkprofile "$UNKNOWN_OPTION_PROFILE" 1 "Profil mit unbekannter Option"; then
    exit 1
fi

# Prüfe auf Fehlermeldung für unbekannte Option
if echo "$output" | grep -q "unknown option"; then
    echo -e "${GREEN}✓ Fehlermeldung für unbekannte Option gefunden${NC}"
else
    echo -e "${YELLOW}⚠️  Fehlermeldung für unbekannte Option nicht gefunden${NC}"
fi

# Test 3: Profil mit Wert außerhalb des Bereichs
echo -e "\n${YELLOW}=== Test 3/5: Profil mit Wert außerhalb des Bereichs ===${NC}"

OUT_OF_RANGE_PROFILE=$(create_profile_file "setoption name Contempt value 9999
setoption name PawnValueMg value 65")

if ! run_checkprofile "$OUT_OF_RANGE_PROFILE" 1 "Profil mit Wert außerhalb Bereich"; then
    exit 1
fi

# Prüfe auf Fehlermeldung für Bereich
if echo "$output" | grep -q "out of range"; then
    echo -e "${GREEN}✓ Fehlermeldung für Bereichsüberschreitung gefunden${NC}"
else
    echo -e "${YELLOW}⚠️  Fehlermeldung für Bereichsüberschreitung nicht gefunden${NC}"
fi

# Test 4: Profil mit Personality/PersonalityFile (sollte Fehler geben)
echo -e "\n${YELLOW}=== Test 4/5: Profil mit Personality/PersonalityFile ===${NC}"

PERSONALITY_PROFILE=$(create_profile_file "setoption name Personality value test
setoption name PawnValueMg value 65")

if ! run_checkprofile "$PERSONALITY_PROFILE" 1 "Profil mit Personality"; then
    exit 1
fi

# Test 5: Profil mit doppelten Optionen
echo -e "\n${YELLOW}=== Test 5/5: Profil mit doppelten Optionen ===${NC}"

DUPE_OPTION_PROFILE=$(create_profile_file "setoption name PawnValueMg value 65
setoption name PawnValueMg value 70")

if ! run_checkprofile "$DUPE_OPTION_PROFILE" 1 "Profil mit doppelten Optionen"; then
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
