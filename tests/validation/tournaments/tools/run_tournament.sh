#!/bin/bash

# SiCE Tournament Test - Automatisches Skript
# Linear Issues: ME-91, ME-92
#
# Projekt-Root wird dynamisch berechnet

TOURNAMENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$TOURNAMENT_DIR"

# Standard-Konfiguration
SYZYGY_PATH="${SYZYGY_PATH:-/usr/local/share/tablebases/syzygy}"
OPENINGS_FILE="$TOURNAMENT_DIR/openings/fastchess_openings.epd"
HASH_SIZE=256
THREADS=1
TIME_CONTROL="500+50"  # 500ms pro Zug + 50ms Increment
ROUNDS=2
CONCURRENCY=1

# Verzeichnisse erstellen
mkdir -p "$TOURNAMENT_DIR/results/fastchess/sice_vs_all/logs"
mkdir -p "$TOURNAMENT_DIR/results/banksia/sice_vs_all/logs"

echo "=========================================="
echo "SiCE Tournament Test"
echo "Linear Issues: ME-91, ME-92"
echo "=========================================="
echo ""

# Funktion: SiCE Build aktualisieren
copy_sice() {
    echo "Aktualisiere SiCE Build..."
    SOURCE=""
    
    # Projekt-Root berechnen
    PROJECT_ROOT="$(cd "$TOURNAMENT_DIR/../../.." && pwd)"
    
    # Mögliche Pfade
    if [ -f "$PROJECT_ROOT/build/sice" ]; then
        SOURCE="$PROJECT_ROOT/build/sice"
    elif [ -f "$PROJECT_ROOT/build/Release/sice" ]; then
        SOURCE="$PROJECT_ROOT/build/Release/sice"
    elif [ -f "$PROJECT_ROOT/SiCE" ]; then
        SOURCE="$PROJECT_ROOT/SiCE"
    fi
    
    if [ -n "$SOURCE" ] && [ -f "$SOURCE" ]; then
        mkdir -p "$TOURNAMENT_DIR/../engines/sice"
        cp "$SOURCE" "$TOURNAMENT_DIR/../engines/sice/sice"
        chmod +x "$TOURNAMENT_DIR/../engines/sice/sice"
        echo "  ✓ SiCE kopiert von: $SOURCE"
    else
        echo "  ⚠ SiCE Build nicht gefunden - verwende bestehendes"
    fi
    echo ""
}

# Funktion: Engines prüfen
check_engines() {
    echo "Prüfe Engines..."
    local missing=0
    
    for engine in sice stockfish arasan; do
        if [ -x "$TOURNAMENT_DIR/engines/$engine/$engine" ]; then
            echo "  ✓ $engine"
        else
            echo "  ✗ $engine FEHLT"
            missing=1
        fi
    done
    
    if [ $missing -ne 0 ]; then
        echo ""
        echo "Fehlende Engines installieren!"
        exit 1
    fi
    echo ""
}

# Funktion: Eröffnungsbuch prüfen/erstellen
check_openings() {
    if [ ! -f "$OPENINGS_FILE" ]; then
        echo "Erstelle Standard-Eröffnungsbuch..."
        cat > "$OPENINGS_FILE" << 'EOF'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1; id "startpos"
r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 4; id "italian"
rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2; id "french"
EOF
        echo "  ✓ Eröffnungsbuch erstellt: $OPENINGS_FILE"
    else
        echo "  ✓ Eröffnungsbuch: $OPENINGS_FILE"
    fi
    echo ""
}

# Funktion: Fastchess Tournament starten
run_fastchess() {
    local config_file="${1:-config/fastchess/sice_vs_all.json}"
    local output_dir="${2:-results/fastchess/sice_vs_all}"
    local games_file="$output_dir/games_$(date +%Y%m%d_%H%M%S).pgn"
    local log_file="$output_dir/logs/fastchess_$(date +%Y%m%d_%H%M%S).log"
    
    echo "=========================================="
    echo "Starte Fastchess Tournament"
    echo "Konfiguration: $config_file"
    echo "Output: $output_dir"
    echo "=========================================="
    echo ""
    
    mkdir -p "$output_dir/logs"
    
    # Engine-Konfigurationen
    SICE_OPTS="cmd=./engines/sice/sice name=SiCE option.Hash=$HASH_SIZE option.Threads=$THREADS option.SyzygyPath=$SYZYGY_PATH"
    STOCKFISH_OPTS="cmd=./engines/stockfish/stockfish name=Stockfish option.Hash=$HASH_SIZE option.Threads=$THREADS option.SyzygyPath=$SYZYGY_PATH"
    ARASAN_OPTS="cmd=./engines/arasan/arasan name=Arasan option.Hash=$HASH_SIZE option.Threads=$THREADS option.Use\ NNUE=false option.SyzygyTbPath=$SYZYGY_PATH option.BookPath=./openings/Perfect2019.bin"
    
    ./tools/fastchess/fastchess \
      -engine $SICE_OPTS \
      -engine $STOCKFISH_OPTS \
      -engine $ARASAN_OPTS \
      -each tc=$TIME_CONTROL \
      -rounds $ROUNDS \
      -concurrency $CONCURRENCY \
      -openings file="$OPENINGS_FILE" format=epd order=sequential \
      -pgnout file="$games_file" notation=san append=false \
      -log file="$log_file" level=info append=false
    
    local exit_code=$?
    
    echo ""
    if [ $exit_code -eq 0 ]; then
        echo "✓ Fastchess Tournament abgeschlossen!"
        echo "  Ergebnisse:"
        echo "    - PGN: $games_file"
        echo "    - Log: $log_file"
        
        # Ergebnisse anzeigen
        if [ -f "$games_file" ]; then
            local game_count=$(grep -c "^\[Event" "$games_file" 2>/dev/null || echo "0")
            echo "    - Partien gespielt: $game_count"
        fi
    else
        echo "✗ Fastchess Tournament mit Fehler beendet (Code: $exit_code)"
    fi
    echo ""
    
    return $exit_code
}

# Funktion: Banksia Tournament starten
run_banksia() {
    local config_file="${1:-config/banksia/sice_vs_all.json}"
    local output_dir="${2:-results/banksia/sice_vs_all}"
    
    echo "=========================================="
    echo "Starte Banksia Tournament"
    echo "Konfiguration: $config_file"
    echo "Output: $output_dir"
    echo "=========================================="
    echo ""
    
    mkdir -p "$output_dir/logs"
    
    ./tools/banksia/banksia \
      -t "$config_file" \
      -yes
    
    local exit_code=$?
    
    echo ""
    if [ $exit_code -eq 0 ]; then
        echo "✓ Banksia Tournament abgeschlossen!"
        echo "  Ergebnisse:"
        echo "    - PGN: $output_dir/games.pgn"
        echo "    - Ergebnisse: $output_dir/results.txt"
        echo "    - Logs: $output_dir/logs/"
    else
        echo "✗ Banksia Tournament mit Fehler beendet (Code: $exit_code)"
    fi
    echo ""
    
    return $exit_code
}

# Hauptmenü
main() {
    copy_sice
    check_engines
    check_openings
    
    echo "Wählen Sie eine Option:"
    echo ""
    echo "1. Fastchess Tournament (SiCE vs Alle)"
    echo "2. Banksia Tournament (SiCE vs Alle)"
    echo "3. Beide Tournaments"
    echo "4. Beenden"
    echo ""
    
    read -r -p "Option: " option
    echo ""
    
    case $option in
        1) run_fastchess ;;
        2) run_banksia ;;
        3) 
            run_banksia
            run_fastchess
            ;;
        4)
            echo "Auf Wiedersehen!"
            exit 0
            ;;
        *)
            echo "Ungültige Option. Bitte wählen Sie 1-4."
            main
            ;;
    esac
}

main
