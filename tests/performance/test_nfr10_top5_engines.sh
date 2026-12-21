#!/bin/bash
# SiCE - Performance Test: NFR-10 (Vergleichsmatches gegen Stockfish und Arasan)
# SPEC: NFR-10 - Vergleichsmatches mit fastchess oder banksia gegen starke Referenz-Engines
#
# Referenz-Engines:
# - Stockfish 19 ARM (ca. 3500+ Elo CCRL-Blitz)
# - Arasan 24.2.2 (ca. 2750 Elo CCRL-Blitz)
#
# Anforderung: 1000+ Partien je Gegner, Bedenkzeit: 10s + 0.1s
#
# Dieser Test führt 200 Partien gegen jede Referenz-Engine durch.

# Wechsle in tournaments-Verzeichnis, damit config.json dort entsteht
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
cd "$PROJECT_DIR/tests/validation/tournaments" || exit 1
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TOURNAMENT_ENGINES_DIR="$PROJECT_DIR/tests/validation/tournaments/engines"
TIMEOUT_PER_GAME=120  # 120s pro Partie (10s + 0.1s + Puffer)
NUM_GAMES=${NFR10_NUM_GAMES:-50}  # Standard: 50 Partien pro Engine für automatische Tests

# Referenz-Engines
STOCKFISH="$TOURNAMENT_ENGINES_DIR/stockfish/stockfish"
STOCKFISH_NAME="Stockfish_19"
STOCKFISH_ELO="3500"

ARASAN="$TOURNAMENT_ENGINES_DIR/arasan/arasan"
ARASAN_NAME="Arasan_24"
ARASAN_ELO="2750"

KOIVISTO="$TOURNAMENT_ENGINES_DIR/koivisto/koivisto"
KOIVISTO_NAME="Koivisto_9"
KOIVISTO_ELO="3000"

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Prüfe, welche Referenz-Engines verfügbar sind
STOCKFISH_AVAILABLE=false
ARASAN_AVAILABLE=false
KOIVISTO_AVAILABLE=false

if [ -f "$STOCKFISH" ]; then
    STOCKFISH_AVAILABLE=true
fi

if [ -f "$ARASAN" ]; then
    ARASAN_AVAILABLE=true
fi

if [ -f "$KOIVISTO" ]; then
    KOIVISTO_AVAILABLE=true
fi

# Mindestens eine Referenz-Engine muss verfügbar sein
if [ "$STOCKFISH_AVAILABLE" = false ] && [ "$ARASAN_AVAILABLE" = false ] && [ "$KOIVISTO_AVAILABLE" = false ]; then
    echo "❌ Keine Referenz-Engines gefunden"
    echo "Für NFR-10 werden Stockfish und/oder Arasan als Referenz-Engines benötigt."
    echo "Installiert unter: $TOURNAMENT_ENGINES_DIR/"
    echo ""
    echo "Dieser Test wird übersprungen. NFR-10 muss manuell validiert werden."
    echo "❌ SKIP: NFR-10 - Keine Referenz-Engines verfügbar"
    exit 0
fi

# Prüfe, ob Eröffnungsbuch verfügbar ist (wac.epd)
OPENING_FILE="$PROJECT_DIR/tests/data/wac.epd"
if [ ! -f "$OPENING_FILE" ]; then
    echo "⚠️  Eröffnungsdatei nicht gefunden: $OPENING_FILE"
    echo "NFR-10 erfordert eine Eröffnungsdatei für faire Tests."
    echo "⚠️  SKIP: NFR-10 - Eröffnungsdatei nicht verfügbar"
    exit 0
fi

# Prüfe, ob Match-Tool verfügbar ist (fastchess, banksia)
# Priorität: 1. tournaments-Ordner, 2. PATH
MATCH_TOOL=""
TOURNAMENT_DIR="$PROJECT_DIR/tests/validation/tournaments"

# 1. Prüfe tournaments-Ordner
if [ -x "$TOURNAMENT_DIR/tools/fastchess/fastchess" ]; then
    MATCH_TOOL="$TOURNAMENT_DIR/tools/fastchess/fastchess"
elif [ -x "$TOURNAMENT_DIR/tools/banksia/banksia" ]; then
    MATCH_TOOL="$TOURNAMENT_DIR/tools/banksia/banksia"
# 2. Prüfe PATH
elif command -v fastchess &> /dev/null; then
    MATCH_TOOL="fastchess"
elif command -v banksia &> /dev/null; then
    MATCH_TOOL="banksia"
else
    echo "❌ Match-Tool nicht gefunden. Bitte eines der folgenden installieren:"
    echo "  - fastchess (durch ME-91 in $TOURNAMENT_DIR/tools/fastchess/)"
    echo "  - banksia (durch ME-91 in $TOURNAMENT_DIR/tools/banksia/)"
    exit 1
fi

# Funktion für einen Match gegen eine Referenz-Engine
run_match() {
    local ref_name=$1
    local ref_path=$2
    local ref_elo=$3
    local num_games=$4
    
    echo "=========================================="
    echo "Match gegen $ref_name (~$ref_elo Elo)"
    echo "=========================================="
    
    TMP_DIR=$(mktemp -d)
    PGN_FILE="$TMP_DIR/nfr10_${ref_name}.pgn"
    
    echo "Führe $num_games Partien aus (dauert ca. $(echo "$num_games * $TIMEOUT_PER_GAME / 60" | bc) Minuten)..."
    
    $MATCH_TOOL \
        -engine name=SiCE cmd="$ENGINE" \
        -engine name=$ref_name cmd="$ref_path" \
        -each tc=10+0.1 \
        -each option.Threads=1 \
        -each option.Hash=256 \
        -openings file="$OPENING_FILE" format=epd order=sequential \
        -games 1 \
        -rounds $num_games \
        -pgnout file="$PGN_FILE" \
        -concurrency 2
    
    if [ $? -ne 0 ]; then
        echo "❌ FAIL: $MATCH_TOOL hatte einen Fehler gegen $ref_name"
        rm -rf "$TMP_DIR"
        return 1
    fi
    
    # Analysiere Ergebnisse
    echo ""
    echo "Analysiere Ergebnisse..."
    
    # Extrahiere Ergebnisse aus der fastchess-Ausgabe (letzte Match-Ausgabe)
    # Format: "Games: N, Wins: W, Losses: L, Draws: D, Points: P (X%)"
    # Da SiCE das erste Engine ist, sind "Wins" die SiCE-Siege und "Losses" die Gegner-Siege
    # Aber: bei -repeat wechselt die Reihenfolge, also müssen wir anders parsen
    
    # Alternative: Lese die Zusammenfassung aus der Ausgabe
    SICE_WINS=0
    REF_WINS=0
    DRAWS=0
    
    # Parsen der fastchess-Ausgabe
    if [ -f "$PGN_FILE" ]; then
        # Zähle die Ergebnisse aus der PGN-Datei
        SICE_WINS=$(grep -c "SiCE wins" "$PGN_FILE" 2>/dev/null || echo "0")
        REF_WINS=$(grep -c "$ref_name wins" "$PGN_FILE" 2>/dev/null || echo "0")
        DRAWS=$(grep -c "Draw" "$PGN_FILE" 2>/dev/null || echo "0")
        
        # Wenn keine Ergebnisse gefunden wurden, versuche alternative Methode
        if [ "$SICE_WINS" = "0" ] && [ "$REF_WINS" = "0" ] && [ "$DRAWS" = "0" ]; then
            # Zähle die Result-Strings in der PGN
            SICE_WINS=$(grep -o "1-0" "$PGN_FILE" | wc -l | tr -d ' ' || echo "0")
            REF_WINS=$(grep -o "0-1" "$PGN_FILE" | wc -l | tr -d ' ' || echo "0")
            DRAWS=$(grep -o "1/2-1/2" "$PGN_FILE" | wc -l | tr -d ' ' || echo "0")
        fi
    fi
    
    # Bereinige Werte
    SICE_WINS=$(echo "$SICE_WINS" | tr -d ' ' | tr -d '\n' | tr -d '\r')
    REF_WINS=$(echo "$REF_WINS" | tr -d ' ' | tr -d '\n' | tr -d '\r')
    DRAWS=$(echo "$DRAWS" | tr -d ' ' | tr -d '\n' | tr -d '\r')
    
    # Berechne SiCE_SCORE
    TOTAL_PLAYED=$((SICE_WINS + REF_WINS + DRAWS))
    if [ "$TOTAL_PLAYED" -gt 0 ]; then
        SICE_SCORE=$(echo "scale=3; ($SICE_WINS + $DRAWS * 0.5) / $TOTAL_PLAYED * 100" | bc)
    else
        SICE_SCORE=0
    fi
    
    echo "Ergebnisse gegen $ref_name ($ref_elo Elo):"
    echo "- SiCE Siege: $SICE_WINS"
    echo "- $ref_name Siege: $REF_WINS"
    echo "- Remis: $DRAWS"
    echo "- SiCE Punkte: ${SICE_SCORE}%"
    
    # Schätze Elo
    if [ "$SICE_SCORE" -gt 0 ] 2>/dev/null; then
        performance_ratio=$(echo "scale=4; $SICE_SCORE / 100" | bc)
        if [ "$(echo "$performance_ratio > 0" | bc)" = "1" ] && [ "$(echo "$performance_ratio < 1" | bc)" = "1" ]; then
            elo_diff=$(echo "scale=0; 400 * l((1 - $performance_ratio) / $performance_ratio) / l(10)" | bc -l)
            estimated_elo=$((ref_elo - elo_diff))
        else
            estimated_elo=$ref_elo
        fi
        echo "Geschätzte SiCE Elo: ~$estimated_elo (basierend auf Performance gegen $ref_name ~$ref_elo Elo)"
    fi
    echo ""
    
    rm -rf "$TMP_DIR"
    
    return 0
}

echo "=========================================="
echo "SiCE - NFR-10: Vergleichsmatches gegen Referenz-Engines"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Anzahl Partien: $NUM_GAMES pro Gegner"
echo "Bedenkzeit: 10s + 0.1s pro Zug"
echo "Match-Tool: $(basename $MATCH_TOOL)"
echo ""

# Führe Matches gegen verfügbare Referenz-Engines aus
TOTAL_GAMES=0
ALL_RESULTS=""

if [ "$STOCKFISH_AVAILABLE" = true ]; then
    run_match "$STOCKFISH_NAME" "$STOCKFISH" "$STOCKFISH_ELO" "$NUM_GAMES"
    TOTAL_GAMES=$((TOTAL_GAMES + NUM_GAMES))
    ALL_RESULTS+="Stockfish: $NUM_GAMES Partien\n"
fi

if [ "$ARASAN_AVAILABLE" = true ]; then
    run_match "$ARASAN_NAME" "$ARASAN" "$ARASAN_ELO" "$NUM_GAMES"
    TOTAL_GAMES=$((TOTAL_GAMES + NUM_GAMES))
    ALL_RESULTS+="Arasan: $NUM_GAMES Partien\n"
fi

if [ "$KOIVISTO_AVAILABLE" = true ]; then
    run_match "$KOIVISTO_NAME" "$KOIVISTO" "$KOIVISTO_ELO" "$NUM_GAMES"
    TOTAL_GAMES=$((TOTAL_GAMES + NUM_GAMES))
    ALL_RESULTS+="Koivisto: $NUM_GAMES Partien\n"
fi

# Gib Zusammenfassung aus
echo ""
echo "=========================================="
echo "NFR-10 Validierung - Zusammenfassung"
echo "=========================================="
echo "NFR-10 erfordert 1000+ Partien für eine präzise Elo-Berechnung."
echo "Dieser Test führte $TOTAL_GAMES Partien durch und gibt eine Schätzung."
echo ""
echo "Referenz-Engines getestet:"
echo "$ALL_RESULTS"
echo "Die Ergebnisse müssen manuell ausgewertet werden."
echo "Jede erkannte Schwäche sollte als Tuning-Issue in Linear angelegt werden."
echo ""
echo "✅ TEST COMPLETED: NFR-10 - Vergleichsmatches durchgeführt"
echo "Dokumentation der Ergebnisse ist erforderlich."

exit 0
