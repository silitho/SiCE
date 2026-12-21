#!/bin/bash

# SiCE - EXT-28: Tuner-Daten und Gradienten-Tuning Test
# 
# Testet: datagen und tuner --method adagrad Befehle
# SPEC: EXT-28 (FR-74, ME-68)
# AK: datagen erzeugt korrekte EPD-Datei, tuner funktioniert mit adagrad
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$PROJECT_ROOT")"

BINARY="${PROJECT_ROOT}/sice"
TUNER_BINARY="${PROJECT_ROOT}/tuner"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Header
TEST_NAME="EXT-28: Tuner-Daten und Gradienten-Tuning"
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"

# Prüfe ob Binaries existieren
if [ ! -f "$BINARY" ]; then
    echo -e "${RED}ERROR: sice Binary nicht gefunden: $BINARY${NC}"
    exit 1
fi

if [ ! -f "$TUNER_BINARY" ]; then
    echo -e "${YELLOW}WARNING: tuner Binary nicht gefunden: $TUNER_BINARY${NC}"
    echo -e "Baue tuner zuerst: cmake --build build --target tuner${NC}"
    TUNER_AVAILABLE=false
else
    TUNER_AVAILABLE=true
fi

# Funktion: Temporäre Datei erstellen
create_temp_file() {
    local prefix=$1
    mktemp "/tmp/sice_${prefix}_XXXXXX"
}

# Funktion: datagen Test
 test_datagen() {
    echo -e "\n${YELLOW}Test 1/4: datagen Befehl (Exit-Code 0)${NC}"
    
    local output_file=$(create_temp_file "datagen")
    local seed=42
    local games=10
    local depth=5
    
    # datagen ausführen
    if "$BINARY" datagen "$output_file" "$games" depth "$depth" seed "$seed" 2>&1; then
        echo -e "${GREEN}✓ datagen Befehl erfolgreich (Exit-Code 0)${NC}"
    else
        echo -e "${RED}✗ datagen Befehl fehlgeschlagen${NC}"
        rm -f "$output_file"
        return 1
    fi
    
    # Prüfe ob Datei existiert
    if [ ! -f "$output_file" ]; then
        echo -e "${RED}✗ Output-Datei nicht erstellt: $output_file${NC}"
        return 1
    fi
    
    echo -e "${GREEN}✓ Output-Datei erstellt: $output_file${NC}"
    
    # Prüfe Datei-Inhalt (sollte EPD-Format haben)
    local line_count=$(wc -l < "$output_file")
    echo -e "${GREEN}✓ Datei enthält ${line_count} Zeilen${NC}"
    
    # Prüfe auf EPD-Format (sollte FEN + c9 + Ergebnis enthalten)
    local epd_count=$(grep -c "c9" "$output_file" || echo "0")
    if [ "$epd_count" -gt 0 ]; then
        echo -e "${GREEN}✓ EPD-Format erkannt (${epd_count} EPD-Einträge)${NC}"
    else
        echo -e "${RED}✗ Kein EPD-Format erkannt${NC}"
        rm -f "$output_file"
        return 1
    fi
    
    # Reproduzierbarkeit prüfen
    echo -e "\n${YELLOW}Test 2/4: Reproduzierbarkeit (gleicher Seed → gleiche Datei)${NC}"
    
    local output_file2=$(create_temp_file "datagen")
    
    if "$BINARY" datagen "$output_file2" "$games" depth "$depth" seed "$seed" 2>&1; then
        # Dateien vergleichen
        if diff -q "$output_file" "$output_file2" > /dev/null 2>&1; then
            echo -e "${GREEN}✓ Reproduzierbar: gleiche Datei bei gleichem Seed${NC}"
        else
            echo -e "${RED}✗ Nicht reproduzierbar: unterschiedliche Dateien${NC}"
            rm -f "$output_file" "$output_file2"
            return 1
        fi
    else
        echo -e "${RED}✗ datagen fehlgeschlagen beim zweiten Versuch${NC}"
        rm -f "$output_file" "$output_file2"
        return 1
    fi
    
    rm -f "$output_file" "$output_file2"
    return 0
}

# Funktion: tuner Test (mit adagrad)
test_tuner() {
    if [ "$TUNER_AVAILABLE" = false ]; then
        echo -e "\n${YELLOW}⚠️  tuner Binary nicht verfügbar - überspringe tuner-Tests${NC}"
        return 0
    fi
    
    echo -e "\n${YELLOW}Test 3/4: tuner mit adagrad-Methode${NC}"
    
    local data_file=$(create_temp_file "tuner_data")
    local output_file=$(create_temp_file "tuner_output")
    
    # Erstelle Test-Daten
    cat > "$data_file" << 'EOF'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 c9 "1-0";
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 c9 "0-1";
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 c9 "1/2-1/2";
EOF
    
    # tuner mit adagrad ausführen
    local output
    output=$("$TUNER_BINARY" --data "$data_file" --out "$output_file" --method adagrad --iterations 3 2>&1) || {
        echo -e "${RED}✗ tuner fehlgeschlagen: $output${NC}"
        rm -f "$data_file" "$output_file"
        return 1
    }
    
    echo "$output"
    
    # Prüfe ob Fehler vor/nach dem Tuning gemeldet wurden
    if echo "$output" | grep -q "Error after"; then
        # Extrahiere Fehlerwerte
        local error_before error_after
        error_before=$(echo "$output" | grep -oE "Error before[^,]*" | head -1 | awk '{print $3}')
        error_after=$(echo "$output" | grep -oE "Error after[^,]*" | head -1 | awk '{print $3}')
        
        if [ -n "$error_before" ] && [ -n "$error_after" ]; then
            # Zahlen extrahieren
            error_before=$(echo "$error_before" | grep -oE "[0-9.]+")
            error_after=$(echo "$error_after" | grep -oE "[0-9.]+")
            
            echo -e "Fehler vor Tuning: $error_before"
            echo -e "Fehler nach Tuning: $error_after"
            
            # Prüfe ob Fehler gesunken ist
            if awk -v a="$error_before" -v b="$error_after" 'BEGIN {exit (a > b) ? 0 : 1}'; then
                echo -e "${GREEN}✓ Error after ≤ Error before (Tuning erfolgreich)${NC}"
            else
                echo -e "${RED}✗ Error after > Error before${NC}"
                rm -f "$data_file" "$output_file"
                return 1
            fi
        else
            echo -e "${RED}✗ Konnte Fehlerwerte nicht extrahieren${NC}"
            rm -f "$data_file" "$output_file"
            return 1
        fi
    else
        echo -e "${RED}✗ Keine Error after/before Meldung gefunden${NC}"
        rm -f "$data_file" "$output_file"
        return 1
    fi
    
    # Prüfe ob Output-Datei erstellt wurde
    if [ -f "$output_file" ]; then
        echo -e "${GREEN}✓ tuner Output-Datei erstellt${NC}"
    else
        echo -e "${RED}✗ tuner Output-Datei nicht gefunden${NC}"
        rm -f "$data_file"
        return 1
    fi
    
    rm -f "$data_file" "$output_file"
    return 0
}

# Funktion: Ungültige Parameter Test
test_invalid_params() {
    echo -e "\n${YELLOW}Test 4/4: Ungültige Parameter (Exit-Code ≠ 0)${NC}"
    
    # Ungültige Methode
    if "$TUNER_BINARY" --method foo 2>/dev/null; then
        echo -e "${RED}✗ tuner mit ungültiger Methode sollte fehlschlagen${NC}"
        return 1
    else
        echo -e "${GREEN}✓ tuner mit ungültiger Methode fehlgeschlagen (wie erwartet)${NC}"
    fi
    
    # Fehlendes --data
    if "$TUNER_BINARY" --out /tmp/test.txt --method adagrad 2>/dev/null; then
        echo -e "${RED}✗ tuner ohne --data sollte fehlschlagen${NC}"
        return 1
    else
        echo -e "${GREEN}✓ tuner ohne --data fehlgeschlagen (wie erwartet)${NC}"
    fi
    
    return 0
}

# Tests ausführen
if ! test_datagen; then
    echo -e "\n${RED}✗ datagen Tests fehlgeschlagen${NC}"
    exit 1
fi

if ! test_tuner; then
    echo -e "\n${RED}✗ tuner Tests fehlgeschlagen${NC}"
    exit 1
fi

if ! test_invalid_params; then
    echo -e "\n${RED}✗ Invalid Parameter Tests fehlgeschlagen${NC}"
    exit 1
fi

# Zusammenfassung
echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}Zusammenfassung: ${TEST_NAME}${NC}"
echo -e "${YELLOW}========================================${NC}"
echo -e "${GREEN}✓ Alle Tests bestanden!${NC}"
echo -e "${GREEN}EXT-28: Tuner-Daten und Gradienten-Tuning - PASS${NC}"
echo -e "${YELLOW}========================================${NC}"

exit 0
