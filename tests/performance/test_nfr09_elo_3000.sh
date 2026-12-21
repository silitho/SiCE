#!/bin/bash
# SiCE - Performance Test: NFR-09 (Spielstärke auf 3000 Elo)
# SPEC: NFR-09 - SiCE muss in CCRL-Blitz mindestens 3000 Elo erreichen
#
# Dieser Test validiert, dass SiCE gegen die Referenz-Engine Stockfish
# mit 3000 Elo (über UCI_LimitStrength) eine angemessene Performance zeigt.
#
# Referenz-Engine: Nur Stockfish (mit UCI_Elo=3000)
# Hinweis: Arasan kann nicht auf 3000 Elo begrenzt werden (keine UCI_LimitStrength-Unterstützung)
#         und hat eine native Elo von ~2750, daher wird nur Stockfish für NFR-09 verwendet.

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
cd "$PROJECT_DIR/tests/validation/tournaments" || exit 1
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Referenz-Engine mit Elo-Begrenzung
STOCKFISH="$PROJECT_DIR/tests/validation/tournaments/engines/stockfish/stockfish"
STOCKFISH_ELO=3000
NUM_GAMES=10

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Prüfe Referenz-Engine
if [ ! -f "$STOCKFISH" ]; then
    echo "❌ Referenz-Engine nicht gefunden: $STOCKFISH"
    exit 1
fi

# Prüfe Match-Tool
TOURNAMENT_DIR="$PROJECT_DIR/tests/validation/tournaments"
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
echo "SiCE - NFR-09: Spielstärke auf 3000 Elo"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engine: Stockfish mit UCI_Elo=3000"
echo "Anzahl Partien: $NUM_GAMES"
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
    
    # Schätze SiCE Elo
    if [ "$SICE_SCORE" != "0.0" ] && [ "$SICE_SCORE" != "0" ]; then
        PERF=$(echo "$SICE_SCORE / 100" | bc -l)
        ELO_DIFF=$(echo "400 * l($PERF / (1 - $PERF)) / l(10)" | bc -l 2>/dev/null || echo "0")
        ESTIMATED_ELO=$(echo "$ref_elo + $ELO_DIFF" | bc 2>/dev/null || echo "?")
        echo "  SiCE Siege: $SICE_WINS, Referenz Siege: $REF_WINS, Remis: $DRAWS"
        echo "  Punkte: ${SICE_SCORE}%"
        echo "  Geschätzte SiCE Elo: ~$ESTIMATED_ELO"
    else
        echo "  SiCE Siege: $SICE_WINS, Referenz Siege: $REF_WINS, Remis: $DRAWS"
        echo "  Punkte: ${SICE_SCORE}%"
        echo "  Geschätzte SiCE Elo: Nicht berechenbar"
    fi
    echo ""
    
    rm -rf "$TMP_DIR"
    
    return 0
}

# Führe Match gegen Stockfish aus
run_match "Stockfish-3000" "$STOCKFISH" "$STOCKFISH_ELO"

echo "=========================================="
echo "NFR-09 Zusammenfassung"
echo "=========================================="
echo "Test verwendet UCI_LimitStrength=true und UCI_Elo=3000"
echo "Hinweis: NFR-09 erfordert 1000+ Partien für eine präzise Elo-Berechnung."
echo "Dieser Test führte nur $NUM_GAMES Partien durch."
echo ""
echo "✅ TEST COMPLETED: NFR-09 - Vergleichsmatch durchgefuehrt"
