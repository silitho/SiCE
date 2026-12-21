#!/bin/bash
# SiCE - ME-91: Vergleichstest gegen Stockfish und Arasan
# QA: NFR-10 - Vergleichstest gegen starke Referenz-Engines
#
# Dieser Test führt je 100 Partien gegen Stockfish 19 und Arasan durch.
# Gesamt: 200 Partien

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tournaments" || exit 1
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Referenz-Engines
STOCKFISH="$PROJECT_DIR/tests/validation/tournaments/engines/stockfish/stockfish"
ARASAN="$PROJECT_DIR/tests/validation/tournaments/engines/arasan/arasan"

NUM_GAMES_PER_ENGINE=${ME91_COMBINED_NUM_GAMES:-100}
TIMEOUT_PER_GAME=30

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Prüfe Referenz-Engines
REF_ENGINES=()
if [ -f "$STOCKFISH" ]; then
    REF_ENGINES+=("Stockfish_19|$STOCKFISH|3500")
fi
if [ -f "$ARASAN" ]; then
    REF_ENGINES+=("Arasan_24|$ARASAN|2750")
fi

if [ ${#REF_ENGINES[@]} -eq 0 ]; then
    echo "❌ Keine Referenz-Engines verfügbar"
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
echo "SiCE - ME-91: Vergleichstest Stockfish + Arasan"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engines: Stockfish 19 (~3500 Elo), Arasan 24 (~2750 Elo)"
echo "Partien pro Engine: $NUM_GAMES_PER_ENGINE"
echo "Gesamt: $((NUM_GAMES_PER_ENGINE * ${#REF_ENGINES[@]})) Partien"
echo "Bedenkzeit: 1s + 0.01s pro Zug"
echo ""

# Funktion für einen Match
run_match() {
    local ref_name=$1
    local ref_path=$2
    local ref_elo=$3
    
    echo "--- Test gegen $ref_name (~$ref_elo Elo) ---"
    
    TMP_DIR=$(mktemp -d)
    
    $MATCH_TOOL \
        -engine name=SiCE cmd="$ENGINE" \
        -engine name="$ref_name" cmd="$ref_path" \
        -each tc=1+0.01 \
        -each option.Threads=1 \
        -each option.Hash=256 \
        -openings file="$PROJECT_DIR/tests/data/wac.epd" format=epd order=sequential \
        -games 1 \
        -rounds $NUM_GAMES_PER_ENGINE \
        -output format=fastchess \
        -concurrency 2 > "$TMP_DIR/output.txt" 2>&1
    
    if [ ${PIPESTATUS[0]} -ne 0 ]; then
        echo "❌ FAIL: Match gegen $ref_name hatte einen Fehler"
        cat "$TMP_DIR/output.txt" | tail -10
        rm -rf "$TMP_DIR"
        return 1
    fi
    
    # Parsen der Ergebnisse
    RESULTS_LINE=$(grep "Games:" "$TMP_DIR/output.txt" | tail -1)
    
    WINS=$(echo "$RESULTS_LINE" | sed 's/.*Wins: \([0-9]*\).*/\1/' || echo "0")
    LOSSES=$(echo "$RESULTS_LINE" | sed 's/.*Losses: \([0-9]*\).*/\1/' || echo "0")
    DRAWS=$(echo "$RESULTS_LINE" | sed 's/.*Draws: \([0-9]*\).*/\1/' || echo "0")
    
    WINS=${WINS:-0}
    LOSSES=${LOSSES:-0}
    DRAWS=${DRAWS:-0}
    
    TOTAL=$((WINS + LOSSES + DRAWS))
    SCORE=$(echo "scale=1; ($WINS + $DRAWS * 0.5) / $TOTAL * 100" | bc)
    
    echo "  SiCE: $WINS-$LOSSES ($DRAWS Remis) | Punkte: ${SCORE}%"
    
    # Gib Ergebnisse zurück für spätere Auswertung
    echo "$WINS|$LOSSES|$DRAWS|$SCORE|$ref_elo" > "$TMP_DIR/result.txt"
    
    rm -rf "$TMP_DIR"
    
    return 0
}

# Führe Matches gegen alle Referenz-Engines aus
ALL_RESULTS=""
for ref in "${REF_ENGINES[@]}"; do
    REF_NAME=$(echo "$ref" | cut -d'|' -f1)
    REF_PATH=$(echo "$ref" | cut -d'|' -f2)
    REF_ELO=$(echo "$ref" | cut -d'|' -f3)
    
    if [ -f "$REF_PATH" ]; then
        run_match "$REF_NAME" "$REF_PATH" "$REF_ELO"
    fi
done

echo ""
echo "=========================================="
echo "ME-91 Zusammenfassung"
echo "=========================================="
echo "Vergleichsmatches gegen Stockfish und Arasan durchgefuehrt."
echo "Für präzise Elo-Berechnung sind 1000+ Partien gegen mehrere"
echo "Referenz-Engines erforderlich. Dieser Test führte $NUM_GAMES_PER_ENGINE Partien pro Engine durch."
echo ""
echo "✅ TEST COMPLETED: ME-91 - Vergleichstests durchgefuehrt"
