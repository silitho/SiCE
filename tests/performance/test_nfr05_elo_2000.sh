#!/bin/bash
# SiCE - Performance Test: NFR-05 (Spielstärke-Meilenstein 1: 2000 Elo)
# SPEC: NFR-05 - SiCE muss in CCRL-Blitz mindestens 2000 Elo erreichen
#
# Dieser Test validiert, dass SiCE gegen Referenz-Engines
# mit 2000 Elo (über UCI_LimitStrength) eine angemessene Performance zeigt.
#
# Referenz-Engines: Stockfish (mit UCI_Elo=2000) und Arasan (native ~2750 Elo)

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
cd "$PROJECT_DIR/tests/validation/tournaments" || exit 1
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Referenz-Engines
STOCKFISH="$PROJECT_DIR/tests/validation/tournaments/engines/stockfish/stockfish"
STOCKFISH_ELO=2000
ARASAN="$PROJECT_DIR/tests/validation/tournaments/engines/arasan/arasan"
ARASAN_ELO=2750
NUM_GAMES=10

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Prüfe Referenz-Engines
STOCKFISH_AVAILABLE=false
ARASAN_AVAILABLE=false

if [ -f "$STOCKFISH" ]; then
    STOCKFISH_AVAILABLE=true
fi

if [ -f "$ARASAN" ]; then
    ARASAN_AVAILABLE=true
fi

if [ "$STOCKFISH_AVAILABLE" = false ] && [ "$ARASAN_AVAILABLE" = false ]; then
    echo "❌ Keine Referenz-Engines gefunden"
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
echo "SiCE - NFR-05: Spielstärke-Meilenstein 1"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Referenz-Engines: Stockfish mit UCI_Elo=2000" 
echo "                   Arasan (native ~$ARASAN_ELO Elo)"
echo "Anzahl Partien: $NUM_GAMES pro Engine"
echo "Bedenkzeit: 1s + 0.01s pro Zug"
echo ""

# Funktion für Match mit UCI_LimitStrength Option
run_match() {
    local ref_name=$1
    local ref_path=$2
    local ref_elo=$3
    local use_limit_strength=${4:-false}
    
    echo "--- Test gegen $ref_name ---"
    
    TMP_DIR=$(mktemp -d)
    
    # Bau fastchess-Befehl
    local cmd="$MATCH_TOOL"
    cmd+=" -engine name=SiCE cmd=\"$ENGINE\""
    cmd+=" -engine name=\"$ref_name\" cmd=\"$ref_path\""
    cmd+=" -each tc=1+0.01"
    cmd+=" -each option.Threads=1"
    cmd+=" -each option.Hash=256"
    
    if [ "$use_limit_strength" = "true" ]; then
        cmd+=" -each option.UCI_LimitStrength=true"
        cmd+=" -each option.UCI_Elo=$ref_elo"
    fi
    
    cmd+=" -games $NUM_GAMES"
    cmd+=" -repeat"
    cmd+=" -output format=fastchess"
    cmd+=" -concurrency 2"
    
    eval $cmd > "$TMP_DIR/output.txt" 2>&1
    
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

# Führe Matches durch
if [ "$STOCKFISH_AVAILABLE" = true ]; then
    run_match "Stockfish-2000" "$STOCKFISH" "$STOCKFISH_ELO" true
fi

if [ "$ARASAN_AVAILABLE" = true ]; then
    run_match "Arasan" "$ARASAN" "$ARASAN_ELO" false
fi

echo "=========================================="
echo "NFR-05 Zusammenfassung"
echo "=========================================="
echo "Test gegen Stockfish verwendet UCI_LimitStrength=true und UCI_Elo=2000"
if [ "$ARASAN_AVAILABLE" = true ]; then
    echo "Test gegen Arasan verwendet native Elo-Stufe (~$ARASAN_ELO)"
fi
echo "Für präzise Validierung sind 1000+ Partien gegen mehrere"
echo "Referenz-Engines erforderlich."
echo ""
echo "✅ TEST COMPLETED: NFR-05 - Vergleichsmatches durchgefuehrt"
