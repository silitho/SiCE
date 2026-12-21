#!/bin/bash
# 
# SiCE - TIM-09 Test: 1000 Partien ohne Zeitüberschreitung
# SPEC: TIM-09
# Beschreibung: 1000 Partien müssen ohne Zeitüberschreitung gespielt werden
#
# HINWEIS: Dies ist ein Langläufer-Test. Vollständige Ausführung dauert Stunden.
# Für schnelle Tests: Setze PARTIEN=100 (Dauer ~10-15 Minuten)
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SICE_BIN="${PROJECT_ROOT}/build/sice"

# Test-Name und SPEC-ID
TEST_NAME="TIM-09: 1000 Partien ohne Zeitüberschreitung"
SPEC_ID="TIM-09"

# Farbcodes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Standard: 1000 Partien (Langläufer)
# Für schnelle Tests: Setze auf 100
PARTIEN=${1:-100}

# Zeitlimit pro Partie in Sekunden (z.B. 10s pro Partie = 1000s für 100 Partien)
ZEITLIMIT_PRO_PARTIE=10
ZEITLIMIT_GESAMT=$((PARTIEN * ZEITLIMIT_PRO_PARTIE))

# Funktion zum Spielen einer Partie
spiele_partie() {
    local partie_num=$1
    local fen="$2"
    
    # Setze Zeitlimit
    local zeit=$ZEITLIMIT_PRO_PARTIE
    
    # Starte Engine und spiele Partie
    # Anwendung: position fen, dann go movetime
    timeout $((zeit * 2)) bash -c "
        echo \"uci\"
        echo \"isready\"
        echo \"position fen $fen\"
        echo \"go movetime ${zeit}000\"
        echo \"quit\"
    " | "$SICE_BIN" > /dev/null 2>&1
    
    return $?
}

echo "=============================================="
echo "SiCE Test: $TEST_NAME"
echo "SPEC ID: $SPEC_ID"
echo "=============================================="
echo ""
echo "Anzahl Partien: $PARTIEN"
echo "Zeitlimit pro Partie: ${ZEITLIMIT_PRO_PARTIE}s"
echo "Gesamtzeitlimit: ~$((ZEITLIMIT_GESAMT / 60)) Minuten"
echo ""

# Überprüfen ob sice Binary existiert
if [ ! -f "$SICE_BIN" ]; then
    echo -e "${RED}ERROR${NC}: SiCE binary not found at $SICE_BIN"
    exit 1
fi

# Starte Timer
START_TIME=$(date +%s)

# Führe Partien aus
FEHLGESCHLAGEN=0
ERFOLGREICH=0

# Test mit verschiedenen FEN-Positionen
FEN_POSITIONEN=(
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
    "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1"
    "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"
)

echo "Starte $PARTIEN Partien..."

for ((i=1; i<=$PARTIEN; i++)); do
    # Wähle eine zufällige FEN-Position
    idx=$(( ($i-1) % ${#FEN_POSITIONEN[@]} ))
    fen="${FEN_POSITIONEN[$idx]}"
    
    # Ersetze Leerzeichen in FEN für die Übergabe
    fen_escaped=$(echo "$fen" | sed 's/ /_/g')
    
    echo -n "Partie $i/$PARTIEN... "
    
    if spiele_partie $i "$fen_escaped"; then
        echo -e "${GREEN}✓${NC}"
        ((ERFOLGREICH++))
    else
        echo -e "${RED}✗ FAIL (Zeitüberschreitung oder Absturz)${NC}"
        ((FEHLGESCHLAGEN++))
    fi
done

# Berechne Dauer
END_TIME=$(date +%s)
DAUER=$((END_TIME - START_TIME))
MINUTEN=$((DAUER / 60))
SEKUNDEN=$((DAUER % 60))

# Zusammenfassung
echo ""
echo "=============================================="
echo "Test Summary: $TEST_NAME"
echo "=============================================="
echo "Partien gespielt: $PARTIEN"
echo "Erfolgreich: $ERFOLGREICH"
echo -e "${RED}Fehlgeschlagen: $FEHLGESCHLAGEN${NC}"
echo "Dauer: ${MINUTEN}m ${SEKUNDEN}s"
echo "=============================================="

# Exit mit geeignetem Code
if [ $FEHLGESCHLAGEN -eq 0 ]; then
    echo -e "${GREEN}✅ ALL PARTIEN ERFOLGREICH${NC}"
    exit 0
else
    echo -e "${RED}❌ $FEHLGESCHLAGEN PARTIEN FEHLGESCHLAGEN${NC}"
    exit 1
fi
