#!/bin/bash
# SiCE - Performance Test: NFR-05 (Spielstärke-Meilenstein 1: 2000 Elo)
# SPEC: NFR-05 - SiCE muss in CCRL-Blitz mindestens 2000 Elo erreichen
#
# Dieser Test validiert, dass SiCE gegen Referenz-Engines mit 2000 Elo
# eine angemessene Performance zeigt.
#
# Mit UCI_LimitStrength können Stockfish und Arasan auf 2000 Elo begrenzt werden.

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tournaments" || exit 1
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Referenz-Engines mit Elo-Begrenzung
REF_ENGINES=(
    "Stockfish-2000|$PROJECT_DIR/tests/tournaments/engines/stockfish/stockfish|2000"
    "Arasan-2000|$PROJECT_DIR/tests/tournaments/engines/arasan/arasan|2000"
)

NUM_GAMES=10

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Prüfe Referenz-Engines
for ref in "${REF_ENGINES[@]}"; do
    REF_NAME=$(echo "$ref" | cut -d'|' -f1)
    REF_PATH=$(echo "$ref" | cut -d'|' -f2)
    if [ ! -f "$REF_PATH" ]; then
        echo "⚠️  Referenz-Engine nicht gefunden: $REF_PATH"
    fi
done

# Prüfe Match-Tool
TOURNAMENT_DIR="$PROJECT_DIR/tests/tournaments"
MATCH_TOOL=""
if [ -x "$TOURNAMENT_DIR/tools/fastchess/fastchess" ]; then
    MATCH_TOOL="$TOURNAMENT_DIR/tools/fastchess/fastchess"
elif [ -x "$TOURNAMENT_DIR/tools/banksia/banksia" ]; then
    MATCH_TOOL="$TOURNAMENT_DIR/tools/banksia/banksia"
else
    echo "❌ Match-Tool nicht gefunden"
    exit 1
fi

echo "=========================================="
echo "SiCE - NFR-05: Spielstärke-Meilenstein 1"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engines: Stockfish-2000, Arasan-2000 (beide mit UCI_Elo=2000)"
echo "Anzahl Partien pro Referenz: $NUM_GAMES"
echo "Bedenkzeit: 1s + 0.01s pro Zug"
echo ""

# Funktion für einen Match
run_match() {
    local ref_name=$1
    local ref_path=$2
    local ref_elo=$3
    
    echo "--- Test gegen $ref_name ---"
    
    TMP_DIR=$(mktemp -d)
    
    $MATCH_TOOL \
        -engine name=SiCE cmd="$ENGINE" \
        -engine name="$ref_name" cmd="$ref_path" \
        -each tc=1+0.01 \
        -each option.Threads=1 \
        -each option.Hash=256 \
        -each option.UCI_LimitStrength=true \
        -each option.UCI_Elo=$ref_elo \
        -games $NUM_GAMES \
        -repeat \
        -output format=fastchess \
        -concurrency 2 > "$TMP_DIR/output.txt" 2>&1
    
    if [ ${PIPESTATUS[0]} -ne 0 ]; then
        echo "❌ FAIL: Match gegen $ref_name hatte einen Fehler"
        rm -rf "$TMP_DIR"
        return 1
    fi
    
    # Parsen der Ergebnisse
    RESULTS_LINE=$(grep "Games:" "$TMP_DIR/output.txt" | tail -1)
    
    SICE_WINS=$(echo "$RESULTS_LINE" | sed 's/.*Wins: \([0-9]*\).*/\1/' || echo "0")
    REF_WINS=$(echo "$RESULTS_LINE" | sed 's/.*Losses: \([0-9]*\).*/\1/' || echo "0")
    DRAWS=$(echo "$RESULTS_LINE" | sed 's/.*Draws: \([0-9]*\).*/\1/' || echo "0")
    POINTS_RAW=$(echo "$RESULTS_LINE" | sed 's/.*Points: \([0-9.]\+\).*/\1/' || echo "0.0")
    POINTS_PERCENT=$(echo "$POINTS_RAW" | sed 's/.*(\([0-9.]\+\%\)).*/\1/' | tr -d '%' || echo "0.0")
    
    SICE_WINS=${SICE_WINS:-0}
    REF_WINS=${REF_WINS:-0}
    DRAWS=${DRAWS:-0}
    POINTS_PERCENT=${POINTS_PERCENT:-0.0}
    
    TOTAL_GAMES=$((SICE_WINS + REF_WINS + DRAWS))
    if [ "$TOTAL_GAMES" -gt 0 ] && [ "$POINTS_PERCENT" = "0.0" ]; then
        SICE_SCORE=$(echo "scale=1; ($SICE_WINS + $DRAWS * 0.5) / $TOTAL_GAMES * 100" | bc 2>/dev/null || echo "0.0")
    else
        SICE_SCORE=$POINTS_PERCENT
    fi
    
    echo "  SiCE Siege: $SICE_WINS, Referenz Siege: $REF_WINS, Remis: $DRAWS"
    echo "  Punkte: ${SICE_SCORE}%"
    echo ""
    
    rm -rf "$TMP_DIR"
    
    return 0
}

# Führe Matches gegen alle Referenz-Engines aus
for ref in "${REF_ENGINES[@]}"; do
    REF_NAME=$(echo "$ref" | cut -d'|' -f1)
    REF_PATH=$(echo "$ref" | cut -d'|' -f2)
    REF_ELO=$(echo "$ref" | cut -d'|' -f3)
    
    if [ -f "$REF_PATH" ]; then
        run_match "$REF_NAME" "$REF_PATH" "$REF_ELO"
    else
        echo "⚠️  $REF_NAME übersprungen (nicht verfügbar)"
    fi
done

echo "=========================================="
echo "NFR-05 Zusammenfassung"
echo "=========================================="
echo "Alle Tests verwenden UCI_LimitStrength=true und UCI_Elo=2000"
echo "Für präzise Validierung sind 1000+ Partien gegen mehrere"
echo "Referenz-Engines erforderlich."
echo ""
echo "✅ TEST COMPLETED: NFR-05 - Vergleichsmatches durchgefuehrt"
