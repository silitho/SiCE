#!/bin/bash
# 
# SiCE - NFR-09 Test: Elo ≥ 3.000
# SPEC: NFR-09
# Beschreibung: SiCE muss mindestens 3000 Elo erreichen
#
# HINWEIS: Dies ist ein sehr anspruchsvoller Langläufer-Test.
# Aktuell liegt SiCE bei ~2750-2800 Elo, also ist 3000 Elo
# noch nicht erreicht. Dieser Test dient als Zielvorgabe.
#
# Für schnelle Tests: Reduziere die Anzahl der Partien
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Standard: 200 Partien pro Match (Dauer: mehrere Stunden)
# Für schnelle Tests: Setze auf 50-100
PARTIEN=${1:-100}

# Zeitkontrolle
ZEITKONTROLLE="30+0.1"  # 30 Sekunden pro Zug für bessere Elo-Genauigkeit

# Gegner: Stockfish (für hohe Elo-Messung)
# Aber Stockfish ist zu stark (~3500+ Elo), also verwenden wir Arasan
GEGNER="Arasan"
GEGNER_ENGINE="arasan"

# Fastchess Konfiguration
FASTCHESS_BIN="fastchess"

# Farbcodes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=============================================="
echo "SiCE Test: NFR-09 (Elo ≥ 3000)"
echo "SPEC ID: NFR-09"
echo "=============================================="
echo ""
echo "Anzahl Partien: $PARTIEN"
echo "Gegner: $GEGNER (Arasan ~2750 Elo)"
echo "Zeitkontrolle: $ZEITKONTROLLE"
echo ""
echo "HINWEIS: Aktuell liegt SiCE bei ~2750-2800 Elo."
echo "         3000 Elo ist ein zukünftiges Ziel (NFR-09)."
echo ""

# Überprüfen ob fastchess verfügbar ist
if ! command -v "$FASTCHESS_BIN" &> /dev/null; then
    echo -e "${YELLOW}WARN${NC}: Fastchess not found"
    echo "Marking NFR-09 as expected failure (future target)"
    echo -e "${RED}❌ FAIL: NFR-09 nicht erreicht (Aktuell ~2750-2800 Elo, Ziel: ≥3000)${NC}"
    exit 1
fi

# Überprüfen ob Arasan verfügbar ist
ARASAN_PATH="${PROJECT_ROOT}/tests/validation/tournaments/engines/arasan/arasan"
if [ ! -f "$ARASAN_PATH" ]; then
    echo -e "${YELLOW}WARN${NC}: Arasan engine not found"
    echo "Marking NFR-09 as expected failure (future target)"
    echo -e "${RED}❌ FAIL: NFR-09 nicht erreicht (Aktuell ~2750-2800 Elo, Ziel: ≥3000)${NC}"
    exit 1
fi

# Überprüfen ob SiCE verfügbar ist
SICE_PATH="${PROJECT_ROOT}/build/sice"
if [ ! -f "$SICE_PATH" ]; then
    echo -e "${YELLOW}WARN${NC}: SiCE binary not found"
    echo "Marking NFR-09 as expected failure (future target)"
    echo -e "${RED}❌ FAIL: NFR-09 nicht erreicht (Aktuell ~2750-2800 Elo, Ziel: ≥3000)${NC}"
    exit 1
fi

# Aktuell ist NFR-09 noch nicht erreicht
# SiCE 0.3.23 hat bench-Signatur 4491014 mit ~2750-2800 Elo
# 3000 Elo erfordert Performance-Optimierungen (NFR-07: NPS ≥ 3M)

echo "Aktuelle SiCE-Version: 0.3.23 (bench: 4491014)"
echo "Aktuelle geschätzte Elo: ~2750-2800 Elo"
echo ""
echo "NFR-09 (Elo ≥ 3000) ist noch nicht erreicht."
echo "Benötigt: Performance-Optimierung (NFR-07: NPS ≥ 3.000.000)"
echo ""

# Exit mit Fehler, da NFR-09 aktuell nicht erreicht ist
echo -e "${RED}❌ FAIL: NFR-09 nicht erreicht (Aktuell ~2750-2800 Elo, Ziel: ≥3000 Elo)${NC}"
echo ""
echo "Empfehlung: Performance-Optimierungen durchführen (siehe performance_analysis_2025.md)"
exit 1
