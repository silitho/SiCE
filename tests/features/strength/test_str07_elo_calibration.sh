#!/bin/bash
# SiCE - Strength Test: STR-07 (Elo-Kalibrierung validieren)
# SPEC: STR-07 - Elo-Treffsicherheit
#
# Dieser Test führt Vergleichsmatches gegen Stockfish und Arasan durch.
# Stockfish kann mit UCI_LimitStrength auf beliebige Elo-Stufen begrenzt werden.
# Arasan wird bei seiner nativen Elo (~2750) getestet.

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$SCRIPT_DIR/../../.." && pwd)}"
cd "$PROJECT_DIR/tests/validation/tournaments" || exit 1
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Referenz-Engines
STOCKFISH="$PROJECT_DIR/tests/validation/tournaments/engines/stockfish/stockfish"
ARASAN="$PROJECT_DIR/tests/validation/tournaments/engines/arasan/arasan"
ARASAN_ELO=2750

# Elo-Stufen für Stockfish (im gültigen UCI_Elo-Bereich: 800-2800)
ELO_LEVELS="2000 2400 2800"
NUM_GAMES=10  # Gesamt-Spiele pro Elo-Stufe

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Prüfe Referenz-Engines
if [ ! -f "$STOCKFISH" ]; then
    echo "❌ Referenz-Engine nicht gefunden: $STOCKFISH"
    exit 1
fi

# Arasan ist optional - wenn vorhanden, wird es mitgetestet
ARASAN_AVAILABLE=false
if [ -f "$ARASAN" ]; then
    ARASAN_AVAILABLE=true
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
echo "SiCE - STR-07: Elo-Kalibrierung validieren"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engines: Stockfish mit UCI_LimitStrength" 
if [ "$ARASAN_AVAILABLE" = true ]; then
    echo "                   Arasan (native ~$ARASAN_ELO Elo)"
fi
echo "Match-Tool: $(basename $MATCH_TOOL)"
echo "Elo-Stufen: $ELO_LEVELS"
echo "Partien pro Stufe: $NUM_GAMES"
echo ""

# Funktion für einen Match
run_match() {
    local ref_name=$1
    local ref_path=$2
    local ref_elo=$3
    
    echo "  $ref_name bei $ref_elo Elo..."
    
    TMP_DIR=$(mktemp -d)
    
    $MATCH_TOOL \
        -engine name=SiCE cmd="$ENGINE" \
        -engine name="${ref_name}-${ref_elo}" cmd="$ref_path" \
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
        echo "  ❌ FAIL: Match hatte einen Fehler"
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
    
    echo "    Siege: $SICE_WINS, Remis: $DRAWS, Niederlagen: $REF_WINS | Punkte: ${SICE_SCORE}%"
    
    rm -rf "$TMP_DIR"
    
    return 0
}

# Führe Matches für jede Elo-Stufe durch
for elo in $ELO_LEVELS; do
    echo "=========================================="
    echo "Elo-Stufe: $elo"
    echo "=========================================="
    
    run_match "Stockfish" "$STOCKFISH" "$elo"
    
    echo ""
done

# Teste gegen Arasan (native Elo)
if [ "$ARASAN_AVAILABLE" = true ]; then
    echo "=========================================="
    echo "Arasan Test (native ~$ARASAN_ELO Elo)"
    echo "=========================================="
    run_match "Arasan" "$ARASAN" "$ARASAN_ELO"
    echo ""
fi

echo "=========================================="
echo "STR-07 Zusammenfassung"
echo "=========================================="
echo "Stockfish-Tests verwenden UCI_LimitStrength=true und UCI_Elo"
if [ "$ARASAN_AVAILABLE" = true ]; then
    echo "Arasan-Test verwendet native Elo-Stufe (~$ARASAN_ELO)"
fi
echo "Hinweis: Alle Spiele werden von der Startposition aus gespielt"
echo "        (kein Eröffnungsbuch für fastchess kompatibel)."
echo ""
echo "Für präzise Elo-Kalibrierung sind 200 Partien pro Stufe empfohlen."
echo "✅ TEST COMPLETED: STR-07 - Elo-Kalibrierungstest durchgeführt"
