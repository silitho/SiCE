#!/bin/bash
# SiCE - Strength Test: STR-07 (Elo-Kalibrierung validieren)
# SPEC: STR-07 - Elo-Treffsicherheit
# Dieser Test führt Vergleichsmatches gegen Stockfish mit verschiedenen Elo-Stufen durch
# und dokumentiert die Ergebnisse.

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
REF_ENGINE="${SICE_REF_ENGINE:-$PROJECT_DIR/tests/tournaments/engines/stockfish/stockfish}"

# Elo-Stufen (im gültigen UCI_Elo-Bereich: 800-2800)
ELO_LEVELS="2000 2400 2800"
NUM_GAMES=10  # Gesamt-Spiele pro Elo-Stufe

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

if [ ! -f "$REF_ENGINE" ]; then
    echo "⚠️  Referenz-Engine nicht gefunden: $REF_ENGINE"
    exit 0
fi

TOURNAMENT_DIR="$PROJECT_DIR/tests/tournaments"
MATCH_TOOL=""

if [ -x "$TOURNAMENT_DIR/fastchess/fastchess" ]; then
    MATCH_TOOL="$TOURNAMENT_DIR/fastchess/fastchess"
elif [ -x "$TOURNAMENT_DIR/banksia/banksia" ]; then
    MATCH_TOOL="$TOURNAMENT_DIR/banksia/banksia"
else
    echo "❌ Match-Tool nicht gefunden"
    exit 1
fi

echo "=========================================="
echo "SiCE - STR-07: Elo-Kalibrierung validieren"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engine: Stockfish 19 (~3500+ Elo)"
echo "Match-Tool: $(basename $MATCH_TOOL)"
echo ""

for elo in $ELO_LEVELS; do
    echo "=========================================="
    echo "Elo-Stufe: $elo"
    echo "=========================================="
    
    TMP_PGN=$(mktemp)
    
    echo "Führe $NUM_GAMES Partien aus..."
    
    # Führe Match aus
    OUTPUT=$($MATCH_TOOL \
        -engine name=SiCE cmd="$ENGINE" option.UCI_LimitStrength=true option.UCI_Elo=$elo \
        -engine name=Reference cmd="$REF_ENGINE" \
        -each tc=10+0.1 \
        -each option.Threads=1 \
        -each option.Hash=256 \
        -games 1 \
        -rounds $NUM_GAMES \
        -pgnout file="$TMP_PGN" \
        -output format=fastchess \
        -concurrency 2 2>&1)
    
    echo "$OUTPUT" | tail -3
    echo ""
    
    # Extrahiere Ergebnisse aus der Ausgabe
    # fastchess gibt aus: "Games: N, Wins: X, Losses: Y, Draws: Z, Points: P (P%)"
    W_LINE=$(echo "$OUTPUT" | grep "Wins:" | tail -1)
    
    # Verwende sed oder awk zur Extraktion (Bash 3 kompatibel)
    SICE_WINS=$(echo "$W_LINE" | sed 's/.*Wins: \([0-9]*\).*/\1/')
    REF_WINS=$(echo "$W_LINE" | sed 's/.*Losses: \([0-9]*\).*/\1/')
    DRAWS=$(echo "$W_LINE" | sed 's/.*Draws: \([0-9]*\).*/\1/')
    POINTS=$(echo "$W_LINE" | sed 's/.*Points: \([0-9.]*\).*/\1/')
    
    # Falls Extraktion fehlschlägt
    SICE_WINS=${SICE_WINS:-0}
    REF_WINS=${REF_WINS:-0}
    DRAWS=${DRAWS:-0}
    POINTS=${POINTS:-0.0}
    
    echo "Ergebnis für Elo $elo:"
    echo "  Siege: $SICE_WINS, Remis: $DRAWS, Niederlagen: $REF_WINS"
    echo "  Punkte: ${POINTS}%"
    echo ""
    
    rm -f "$TMP_PGN"
done

echo "=========================================="
echo "STR-07 Zusammenfassung"
echo "=========================================="
echo "Referenz-Engine: Stockfish 19 (~3500+ Elo)"
echo "Hinweis: Alle Spiele werden von der Startposition aus gespielt"
echo "        (kein Eröffnungsbuch verfügbar für fastchess)."
echo ""
echo "✅ TEST COMPLETED: STR-07 - Elo-Kalibrierungstest durchgeführt"
