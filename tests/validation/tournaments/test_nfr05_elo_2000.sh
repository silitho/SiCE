#!/bin/bash
# 
# SiCE - NFR-05 Test: Elo-Meilenstein 1 (2000 Elo)
# SPEC: NFR-05
# Beschreibung: SiCE muss mindestens 2000 Elo erreichen
#
# HINWEIS: Dies ist ein Langläufer-Test. Vollständige Ausführung dauert Stunden.
# Für schnelle Tests: Reduziere die Anzahl der Partien
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Standard: 100 Partien pro Match (Dauer: ~1-2 Stunden)
# Für schnelle Tests: Setze auf 20-50
PARTIEN=${1:-50}

# Zeitkontrolle für schnelle Tests
ZEITKONTROLLE="10+0.1"  # 10 Sekunden pro Zug + 0.1s Increment

# Gegner für Elo-Messung (Arasan ~2750 Elo ist gut für 2000+ Test)
GEGNER="Arasan"
GEGNER_ENGINE="arasan"

# Fastchess Konfiguration
FASTCHESS_BIN="fastchess"
FASTCHESS_CONFIG="${SCRIPT_DIR}/config/fastchess/sice_vs_arasan_nfr05.json"

# Farbcodes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=============================================="
echo "SiCE Test: NFR-05 (Elo-Meilenstein 1: 2000 Elo)"
echo "SPEC ID: NFR-05"
echo "=============================================="
echo ""
echo "Anzahl Partien: $PARTIEN"
echo "Gegner: $GEGNER (Arasan ~2750 Elo)"
echo "Zeitkontrolle: $ZEITKONTROLLE"
echo ""

# Überprüfen ob fastchess verfügbar ist
if ! command -v "$FASTCHESS_BIN" &> /dev/null; then
    echo -e "${RED}ERROR${NC}: Fastchess not found"
    echo "Please install fastchess or add it to PATH"
    exit 1
fi

# Überprüfen ob Arasan verfügbar ist
ARASAN_PATH="${PROJECT_ROOT}/tests/validation/tournaments/engines/arasan/arasan"
if [ ! -f "$ARASAN_PATH" ]; then
    echo -e "${RED}ERROR${NC}: Arasan engine not found at $ARASAN_PATH"
    exit 1
fi

# Überprüfen ob SiCE verfügbar ist
SICE_PATH="${PROJECT_ROOT}/build/sice"
if [ ! -f "$SICE_PATH" ]; then
    echo -e "${RED}ERROR${NC}: SiCE binary not found at $SICE_PATH"
    exit 1
fi

# Temporäre Konfiguration erstellen
TMP_CONFIG=$(mktemp)
cat > "$TMP_CONFIG" << EOF
{
  "tournaments": [
    {
      "name": "SiCE vs Arasan NFR-05",
      "players": [
        {"name": "SiCE", "cmd": "${SICE_PATH}", "args": []},
        {"name": "Arasan", "cmd": "${ARASAN_PATH}", "args": []}
      ],
      "games": $PARTIEN,
      "time_control": {"type": "tc", "value": "${ZEITKONTROLLE}"},
      "mode": "all-vs-all",
      "rounds": 1,
      "book": "none",
      "book_depth": -1,
      "openscore_format": "pgn",
      "output": "results/nfr05_elo_2000"
    }
  ]
}
EOF

# Tournament ausführen
echo "Starte Tournament..."
echo "Output wird in results/nfr05_elo_2000/ gespeichert"

# Fastchess ausführen
if ! "$FASTCHESS_BIN" -f "$TMP_CONFIG" > /tmp/fastchess_nfr05.log 2>&1; then
    echo -e "${RED}ERROR${NC}: Fastchess Tournament fehlgeschlagen"
    cat /tmp/fastchess_nfr05.log
    rm -f "$TMP_CONFIG"
    exit 1
fi

# Ergebnisse auswerten
RESULTS_DIR="${PROJECT_ROOT}/results/nfr05_elo_2000"
if [ ! -d "$RESULTS_DIR" ]; then
    echo -e "${RED}ERROR${NC}: Results directory not found"
    rm -f "$TMP_CONFIG"
    exit 1
fi

# PGN-Datei finden
PGN_FILE=$(find "$RESULTS_DIR" -name "*.pgn" | head -1)
if [ ! -f "$PGN_FILE" ]; then
    echo -e "${RED}ERROR${NC}: PGN file not found"
    rm -f "$TMP_CONFIG"
    exit 1
fi

# Ergebnisse mit banksia-cli analysieren (falls verfügbar)
# Oder manuell die Statistik aus dem PGN extrahieren
SICE_WINS=0
SICE_DRAWS=0
SICE_LOSSES=0

while IFS= read -r line; do
    if echo "$line" | grep -q "SiCE"; then
        # Extrahiere das Ergebnis
        if echo "$line" | grep -q "*"; then
            SICE_DRAWS=$((SICE_DRAWS + 1))
        elif echo "$line" | grep -q "1-0" && echo "$line" | grep -q "SiCE.*1"; then
            SICE_WINS=$((SICE_WINS + 1))
        elif echo "$line" | grep -q "0-1" && echo "$line" | grep -q "SiCE.*0"; then
            SICE_LOSSES=$((SICE_LOSSES + 1))
        elif echo "$line" | grep -q "1-0" && echo "$line" | grep -q "SiCE.*0"; then
            SICE_LOSSES=$((SICE_LOSSES + 1))
        elif echo "$line" | grep -q "0-1" && echo "$line" | grep -q "SiCE.*1"; then
            SICE_WINS=$((SICE_WINS + 1))
        fi
    fi
done < "$PGN_FILE"

TOTAL_GAMES=$((SICE_WINS + SICE_DRAWS + SICE_LOSSES))
POINTS=$((SICE_WINS * 2 + SICE_DRAWS))  # 2 Punkte für Sieg, 1 für Remis
MAX_POINTS=$((TOTAL_GAMES * 2))
PERCENTAGE=$((POINTS * 100 / MAX_POINTS))

# Elo-Schätzung (sehr grob)
# Arasan ~2750 Elo, bei 50% Punkte wäre SiCE ~2750 Elo
# Bei 40% Punkten wäre SiCE ~2600 Elo
# Bei 30% Punkten wäre SiCE ~2400 Elo
# Bei 20% Punkten wäre SiCE ~2100 Elo
# Bei 10% Punkten wäre SiCE ~1700 Elo

# Grobe Elo-Schätzung basierend auf Ergebnis
if [ $PERCENTAGE -ge 45 ]; then
    ELO_ESTIMATE=$((2750 - (2750 - 2000) * (50 - PERCENTAGE) / 5))
else
    ELO_ESTIMATE=$((2750 - (2750 - 2000) * (50 - PERCENTAGE) / 5))
fi

# Einfachere Schätzung: Wenn SiCE mehr als 25% der Punkte holt, ist es über 2000 Elo
if [ $PERCENTAGE -ge 25 ]; then
    ELO.Status="PASS (geschätzt >2000 Elo)"
else
    ELO.Status="FAIL (geschätzt <2000 Elo)"
fi

# Zusammenfassung
echo ""
echo "=============================================="
echo "Test Summary: NFR-05 (Elo-Meilenstein 1)"
echo "=============================================="
echo "Partien: $TOTAL_GAMES"
echo "SiCE Siege: $SICE_WINS"
echo "SiCE Remis: $SICE_DRAWS"
echo "SiCE Niederlagen: $SICE_LOSSES"
echo "Punkte: $POINTS/$MAX_POINTS ($PERCENTAGE%)"
echo "Geschätzte Elo: ~$ELO_ESTIMATE"
echo ""
echo "NFR-05 Status: $ELO.Status"
echo "=============================================="

# Aufräumen
rm -f "$TMP_CONFIG"

# Exit mit geeignetem Code
if [ $PERCENTAGE -ge 25 ]; then
    echo -e "${GREEN}✅ PASS: NFR-05 erreicht (geschätzte Elo > 2000)${NC}"
    exit 0
else
    echo -e "${RED}❌ FAIL: NFR-05 nicht erreicht (geschätzte Elo < 2000)${NC}"
    exit 1
fi
