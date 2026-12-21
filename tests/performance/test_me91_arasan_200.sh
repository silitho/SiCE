#!/bin/bash
# SiCE - ME-91: 200 Partien gegen Arasan
# User-Anforderung: "spiele auch 200 partien gegen arasan"

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tournaments" || exit 1
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TOURNAMENT_ENGINES_DIR="$PROJECT_DIR/tests/validation/tournaments/engines"
ARASAN="$TOURNAMENT_ENGINES_DIR/arasan/arasan"
TIMEOUT_PER_GAME=120
NUM_GAMES=200

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

if [ ! -f "$ARASAN" ]; then
    echo "❌ Arasan not found: $ARASAN"
    exit 1
fi

MATCH_TOOL="$PROJECT_DIR/tests/validation/tournaments/tools/fastchess/fastchess"
if [ ! -x "$MATCH_TOOL" ]; then
    echo "❌ Match-Tool not found: $MATCH_TOOL"
    exit 1
fi

echo "=========================================="
echo "ME-91: 200 Partien gegen Arasan (~2750 Elo)"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engine: Arasan (~2750 Elo)"
echo "Anzahl Partien: $NUM_GAMES"
echo "Bedenkzeit: 10s + 0.1s pro Zug"
echo ""

TMP_DIR=$(mktemp -d)
PGN_FILE="$TMP_DIR/me91_arasan_200.pgn"

echo "Führe $NUM_GAMES Partien aus (dauert ca. $(echo "$NUM_GAMES * $TIMEOUT_PER_GAME / 60" | bc) Minuten)..."

$MATCH_TOOL \
    -engine name=SiCE cmd="$ENGINE" \
    -engine name=Arasan cmd="$ARASAN" \
    -each tc=10+0.1 \
    -each option.Threads=1 \
    -each option.Hash=256 \
    -openings file="$PROJECT_DIR/tests/data/wac.epd" format=epd order=sequential \
    -games 1 \
    -rounds $NUM_GAMES \
    -pgnout file="$PGN_FILE" \
    -concurrency 4

if [ $? -ne 0 ]; then
    echo "❌ FAIL: Match hatte einen Fehler"
    rm -rf "$TMP_DIR"
    exit 1
fi

echo ""
echo "Analysiere Ergebnisse..."

# Extrahiere Ergebnisse aus PGN
SICE_WINS=$(grep -o "1-0" "$PGN_FILE" | wc -l | tr -d ' ')
REF_WINS=$(grep -o "0-1" "$PGN_FILE" | wc -l | tr -d ' ')
DRAWS=$(grep -o "1/2-1/2" "$PGN_FILE" | wc -l | tr -d ' ')

TOTAL_PLAYED=$((SICE_WINS + REF_WINS + DRAWS))
if [ "$TOTAL_PLAYED" -gt 0 ]; then
    SICE_SCORE=$(echo "scale=3; ($SICE_WINS + $DRAWS * 0.5) / $TOTAL_PLAYED * 100" | bc)
    
    # Schätze Elo
    performance_ratio=$(echo "scale=4; $SICE_SCORE / 100" | bc)
    if [ "$(echo "$performance_ratio > 0" | bc)" = "1" ] && [ "$(echo "$performance_ratio < 1" | bc)" = "1" ]; then
        elo_diff=$(echo "scale=0; 400 * l((1 - $performance_ratio) / $performance_ratio) / l(10)" | bc -l)
        estimated_elo=$((2750 - elo_diff))
    else
        estimated_elo=2750
    fi
else
    SICE_SCORE=0
    estimated_elo=2750
fi

echo ""
echo "=========================================="
echo "Ergebnisse gegen Arasan (~2750 Elo)"
echo "=========================================="
echo "- SiCE Siege: $SICE_WINS"
echo "- Arasan Siege: $REF_WINS"
echo "- Remis: $DRAWS"
echo "- SiCE Punkte: ${SICE_SCORE}%"
echo "- Geschätzte SiCE Elo: ~$estimated_elo"
echo ""
echo "✅ ME-91: 200 Partien gegen Arasan abgeschlossen"

rm -rf "$TMP_DIR"
