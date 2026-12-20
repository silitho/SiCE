#!/bin/bash
# SiCE - ME-91: 200 Partien gegen Arasan
# QA: NFR-10 - Vergleichstest gegen Stockfish ARM
#
# Dieser Test führt 200 Partien gegen Arasan durch, um die Spielstärke zu validieren.
# Arasan wird ohne Elo-Begrenzung gespielt (volle Stärke, ~2700-2800 Elo).

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tournaments" || exit 1
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
REF_ENGINE="$PROJECT_DIR/tests/tournaments/engines/arasan/arasan"
REF_ENGINE_NAME="Arasan_24"
REF_ELO="2750"  # Arasan 24.x hat ca. 2700-2800 Elo in CCRL-Blitz

NUM_GAMES=200
TIMEOUT_PER_GAME=30  # 1s+0.01s pro Zug

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

if [ ! -f "$REF_ENGINE" ]; then
    echo "❌ Referenz-Engine nicht gefunden: $REF_ENGINE"
    exit 1
fi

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
echo "SiCE - ME-91: 200 Partien gegen Arasan"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engine: $REF_ENGINE_NAME (Arasan 24.2.2, ~$REF_ELO Elo)"
echo "Anzahl Partien: $NUM_GAMES"
echo "Bedenkzeit: 1s + 0.01s pro Zug"
echo ""

# Führe Match in einem Block aus
# Mit -games N -repeat wird N Partien pro Paar gespielt
# Mit -rounds M werden die Partien M mal wiederholt
# Gesamt: N * M Partien pro Engine-Paar

TMP_DIR=$(mktemp -d)

echo "Führe $NUM_GAMES Partien aus (dauert ca. $(echo "$NUM_GAMES * $TIMEOUT_PER_GAME / 60" | bc) Minuten)..."

$MATCH_TOOL \
    -engine name=SiCE cmd="$ENGINE" \
    -engine name="$REF_ENGINE_NAME" cmd="$REF_ENGINE" \
    -each tc=1+0.01 \
    -each option.Threads=1 \
    -each option.Hash=256 \
    -games 1 \
    -rounds $NUM_GAMES \
    -output format=fastchess \
    -concurrency 2 > "$TMP_DIR/output.txt" 2>&1

if [ ${PIPESTATUS[0]} -ne 0 ]; then
    echo "❌ FAIL: Match hatte einen Fehler"
    cat "$TMP_DIR/output.txt" | tail -20
    rm -rf "$TMP_DIR"
    exit 1
fi

# Parsen der Ergebnisse
RESULTS_LINE=$(grep "Games:" "$TMP_DIR/output.txt" | tail -1)

TOTAL_WINS=$(echo "$RESULTS_LINE" | sed 's/.*Wins: \([0-9]*\).*/\1/' || echo "0")
TOTAL_LOSS=$(echo "$RESULTS_LINE" | sed 's/.*Losses: \([0-9]*\).*/\1/' || echo "0")
TOTAL_DRAW=$(echo "$RESULTS_LINE" | sed 's/.*Draws: \([0-9]*\).*/\1/' || echo "0")

TOTAL_WINS=${TOTAL_WINS:-0}
TOTAL_LOSS=${TOTAL_LOSS:-0}
TOTAL_DRAW=${TOTAL_DRAW:-0}

# Berechne Gesamtpunktzahl
TOTAL_GAMES=$((TOTAL_WINS + TOTAL_LOSS + TOTAL_DRAW))
SICE_SCORE=$(echo "scale=1; ($TOTAL_WINS + $TOTAL_DRAW * 0.5) / $TOTAL_GAMES * 100" | bc)

echo ""
echo "=========================================="
echo "ME-91 Ergebnisse ($NUM_GAMES Partien gegen Arasan)"
echo "=========================================="
echo "- SiCE Siege: $TOTAL_WINS"
echo "- Arasan Siege: $TOTAL_LOSS"
echo "- Remis: $TOTAL_DRAW"
echo "- SiCE Punkte: ${SICE_SCORE}%"
echo ""

# Schätze SiCE Elo
if [ "$SICE_SCORE" != "0" ] && [ "$SICE_SCORE" != "0.0" ]; then
    PERF=$(echo "$SICE_SCORE / 100" | bc -l)
    # Elo-Differenz = 400 * log10(P / (1 - P))
    ELO_DIFF=$(echo "400 * l($PERF / (1 - $PERF)) / l(10)" | bc -l 2>/dev/null || echo "0")
    ESTIMATED_ELO=$(echo "$REF_ELO + $ELO_DIFF" | bc 2>/dev/null || echo "?")
    echo "Geschätzte SiCE Elo: ~$ESTIMATED_ELO (basierend auf Performance gegen Arasan ~$REF_ELO Elo)"
else
    echo "Geschätzte SiCE Elo: Nicht berechenbar"
fi

echo ""
echo "=========================================="
echo "ME-91 Validierung"
echo "=========================================="
echo "Für präzise Elo-Berechnung sind 1000+ Partien gegen mehrere"
echo "Referenz-Engines erforderlich. Dieser Test führte $NUM_GAMES Partien durch."
echo ""
echo "✅ TEST COMPLETED: ME-91 - 200 Partien gegen Arasan durchgefuehrt"

rm -rf "$TMP_DIR"
