#!/bin/bash
# SiCE - Performance Test: NFR-10 (Vergleichsmatches gegen Stockfish)
# SPEC: NFR-10 - Vergleichsmatches mit fastchess oder banksia gegen starke Referenz-Engines
#
# Da nur noch Stockfish 19 als Referenz-Engine verfügbar ist, führt dieser Test
# Vergleichsmatches gegen Stockfish durch.
#
# Referenz: Stockfish 19 ARM (ca. 3500+ Elo CCRL-Blitz)
#
# Anforderung: 1000+ Partien je Gegner, Bedenkzeit: 10s + 0.1s
#
# Dieser Test führt eine verkürzte Version durch (50 Partien) und dokumentiert die Ergebnisse.

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tournaments" || exit 1
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TOURNAMENT_ENGINES_DIR="$PROJECT_DIR/tests/tournaments/engines"
TIMEOUT_PER_GAME=120  # 120s pro Partie (10s + 0.1s + Puffer)
NUM_GAMES=50

# Referenz-Engine: Stockfish 19 ARM
REF_ENGINE="$TOURNAMENT_ENGINES_DIR/stockfish/stockfish"
REF_ENGINE_NAME="Stockfish_19"
REF_ELO="3500"

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Prüfe, ob Referenz-Engine verfügbar ist
if [ ! -f "$REF_ENGINE" ]; then
    echo "⚠️  Referenz-Engine nicht gefunden: $REF_ENGINE"
    echo "Für NFR-10 wird Stockfish 19 als Referenz-Engine benötigt."
    echo "Installiert unter: $TOURNAMENT_ENGINES_DIR/stockfish/stockfish"
    echo ""
    echo "Dieser Test wird übersprungen. NFR-10 muss manuell validiert werden."
    echo "⚠️  SKIP: NFR-10 - Referenz-Engine nicht verfügbar"
    exit 0
fi

# Prüfe, ob Eröffnungsbuch verfügbar ist
OPENING_BOOK="${SICE_OPENING_BOOK:-$PROJECT_DIR/tests/tournaments/openings/diverse_openings.pgn}"
if [ ! -f "$OPENING_BOOK" ]; then
    echo "⚠️  Eröffnungsbuch nicht gefunden: $OPENING_BOOK"
    echo "NFR-10 erfordert ein ausgewogenes Eröffnungsbuch für faire Tests."
    echo "Hinweis: Eröffnungsbuch kann mit install_engines.sh installiert werden (ME-91)"
    echo "⚠️  SKIP: NFR-10 - Eröffnungsbuch nicht verfügbar"
    exit 0
fi

# Prüfe, ob Match-Tool verfügbar ist (fastchess, banksia oder cutechess-cli)
# Priorität: 1. tournaments-Ordner, 2. PATH, 3. Fallback
MATCH_TOOL=""

# 1. Prüfe tournaments-Ordner
if [ -x "$PROJECT_DIR/tests/tournaments/fastchess/fastchess" ]; then
    MATCH_TOOL="$PROJECT_DIR/tests/tournaments/fastchess/fastchess"
elif [ -x "$PROJECT_DIR/tests/tournaments/banksia/banksia" ]; then
    MATCH_TOOL="$PROJECT_DIR/tests/tournaments/banksia/banksia"
# 2. Prüfe PATH
elif command -v fastchess &> /dev/null; then
    MATCH_TOOL="fastchess"
elif command -v banksia &> /dev/null; then
    MATCH_TOOL="banksia"
elif command -v fastchess-cli &> /dev/null; then
    MATCH_TOOL="fastchess-cli"
elif command -v banksia-cli &> /dev/null; then
    MATCH_TOOL="banksia-cli"
elif command -v cutechess-cli &> /dev/null; then
    MATCH_TOOL="cutechess-cli"
else
    echo "❌ Match-Tool nicht gefunden. Bitte eines der folgenden installieren:"
    echo "  - fastchess (durch ME-91 in $PROJECT_DIR/tests/tournaments/fastchess/)"
    echo "  - banksia (durch ME-91 in $PROJECT_DIR/tests/tournaments/banksia/)"
    echo "  - cutechess-cli (Fallback: Ubuntu/Debian: sudo apt-get install cutechess, macOS: brew install cutechess)"
    exit 1
fi

echo "=========================================="
echo "SiCE - NFR-10: Vergleichsmatch gegen Stockfish 19"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engine: $REF_ENGINE_NAME (Elo: ~$REF_ELO)"
echo "Anzahl Partien: $NUM_GAMES"
echo "Bedenkzeit: 10s + 0.1s pro Zug"
echo ""

# Erstelle temporäres Verzeichnis für PGN-Dateien
TMP_DIR=$(mktemp -d)
PGN_FILE="$TMP_DIR/nfr10_stockfish.pgn"

# Führe Match aus
 echo "Führe Match aus (dauert ca. $(echo "$NUM_GAMES * $TIMEOUT_PER_GAME / 60" | bc) Minuten)..."

$MATCH_TOOL \
    -engine name=SiCE cmd="$ENGINE" \
    -engine name=$REF_ENGINE_NAME cmd="$REF_ENGINE" \
    -each tc=10+0.1 \
    -each option.Threads=1 \
    -each option.Hash=256 \
    -openings file="$OPENING_BOOK" format=pgn order=random \
    -games $NUM_GAMES \
    -repeat \
    -pgnout "$PGN_FILE" \
    -resultformat normal \
    -concurrency 2

if [ $? -ne 0 ]; then
    echo "❌ FAIL: $MATCH_TOOL hatte einen Fehler"
    rm -rf "$TMP_DIR"
    exit 1
fi

# Analysiere Ergebnisse
 echo ""
 echo "Analysiere Ergebnisse..."

# Extrahiere Ergebnisse aus PGN
SICE_WINS=$(grep -c "SiCE wins" "$PGN_FILE" 2>/dev/null || echo "0")
REF_WINS=$(grep -c "$REF_ENGINE_NAME wins" "$PGN_FILE" 2>/dev/null || echo "0")
DRAWS=$((NUM_GAMES - SICE_WINS - REF_WINS))

SICE_SCORE=$(echo "scale=3; ($SICE_WINS + $DRAWS * 0.5) / $NUM_GAMES * 100" | bc)

echo ""
echo "=========================================="
echo "Ergebnisse gegen $REF_ENGINE_NAME ($REF_ELO Elo)"
echo "=========================================="
echo "- SiCE Siege: $SICE_WINS"
echo "- $REF_ENGINE_NAME Siege: $REF_WINS"
echo "- Remis: $DRAWS"
echo "- SiCE Punkte: ${SICE_SCORE}%"
echo ""

# Schätze Elo basierend auf Performance
# Vereinfachte Elo-Differenz-Formel:
# Bei einer Performance von P% gegen eine R Elo Engine:
# SiCE_Elo = R - 400 * log10(1/P - 1)
# Für P = 0.5: SiCE_Elo = R (gleiche Stärke)
# Für P = 0.4: SiCE_Elo = R - 400 * log10(1/0.4 - 1) = R - 400 * log10(1.5) ≈ R - 120
# Für P = 0.3: SiCE_Elo ≈ R - 250
# Für P = 0.2: SiCE_Elo ≈ R - 400
# Für P = 0.1: SiCE_Elo ≈ R - 600

if [ "$SICE_SCORE" -gt 0 ] 2>/dev/null; then
    # Berechne geschätzte Elo
    performance_ratio=$(echo "scale=4; $SICE_SCORE / 100" | bc)
    # Elo-Differenz = -400 * log10(1/performance_ratio - 1)
    # Aber wenn performance_ratio < 0.5, wird 1/performance_ratio - 1 negativ
    # Verwende absolute Formel: Elo_diff = 400 * log10(performance_ratio / (1 - performance_ratio))
    if [ "$(echo "$performance_ratio > 0.5" | bc)" = "1" ]; then
        elo_diff=$(echo "scale=0; 400 * l($performance_ratio / (1 - $performance_ratio)) / l(10)" | bc -l)
        estimated_elo=$((REF_ELO + elo_diff))
    else
        elo_diff=$(echo "scale=0; 400 * l((1 - $performance_ratio) / $performance_ratio) / l(10)" | bc -l)
        estimated_elo=$((REF_ELO - elo_diff))
    fi
    echo "Geschätzte SiCE Elo: ~$estimated_elo (basierend auf Performance gegen $REF_ENGINE_NAME ~$REF_ELO Elo)"
    echo ""
    echo "Hinweis: Dies ist eine grobe Schätzung. Für genaue Elo-Berechnung sind"
    echo "1000+ Partien gegen mehrere Referenz-Engines erforderlich."
fi

# Gib Zusammenfassung aus
echo ""
echo "=========================================="
echo "NFR-10 Validierung"
echo "=========================================="
echo "NFR-10 erfordert 1000+ Partien für eine präzise Elo-Berechnung."
echo "Dieser Test führte nur $NUM_GAMES Partien durch und gibt eine Schätzung."
echo ""
echo "Die Ergebnisse müssen manuell ausgewertet werden."
echo "Jede erkannte Schwäche sollte als Tuning-Issue in Linear angelegt werden."
echo ""
echo "✅ TEST COMPLETED: NFR-10 - Vergleichsmatch durchgeführt"
echo "Dokumentation der Ergebnisse ist erforderlich."

# Aufräumen
rm -rf "$TMP_DIR"

exit 0
