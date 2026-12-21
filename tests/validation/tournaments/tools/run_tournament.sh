#!/bin/bash

# SiCE Tournament Test - Automatisches Skript
# Linear Issues: ME-91, ME-92
#
# Projekt-Root: /Users/michael_erdmann/Projekte/SiCE/
# Tournament-Verzeichnis: /Users/michael_erdmann/Projekte/SiCE/tests/tournaments/

TOURNAMENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$TOURNAMENT_DIR"

# Standard-Konfiguration
SYZYGY_PATH="/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"
OPENINGS_FILE="$TOURNAMENT_DIR/openings/fastchess_openings.epd"
HASH_SIZE=256
THREADS=1
TIME_CONTROL="10+0"  # 10ms pro Zug + 0ms Increment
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
    
    # Mögliche Pfade
    if [ -f "/Users/michael_erdmann/Projekte/SiCE/build/sice" ]; then
        SOURCE="/Users/michael_erdmann/Projekte/SiCE/build/sice"
    elif [ -f "/Users/michael_erdmann/Projekte/SiCE/build/Release/sice" ]; then
        SOURCE="/Users/michael_erdmann/Projekte/SiCE/build/Release/sice"
    elif [ -f "/Users/michael_erdmann/Projekte/SiCE/SiCE" ]; then
        SOURCE="/Users/michael_erdmann/Projekte/SiCE/SiCE"
    fi
    
    if [ -n "$SOURCE" ] && [ -f "$SOURCE" ]; then
        mkdir -p "$TOURNAMENT_DIR/engines/sice"
        cp "$SOURCE" "$TOURNAMENT_DIR/engines/sice/sice"
        chmod +x "$TOURNAMENT_DIR/engines/sice/sice"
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
    
    ./tools/fastchess/fastchess \
      -engine cmd=./engines/sice/sice name=SiCE option.Hash=$HASH_SIZE option.Threads=$THREADS option.SyzygyPath="$SYZYGY_PATH" \
      -engine cmd=./engines/stockfish/stockfish name=Stockfish option.Hash=$HASH_SIZE option.Threads=$THREADS option.SyzygyPath="$SYZYGY_PATH" \
      -engine cmd=./engines/arasan/arasan name=Arasan option.Hash=$HASH_SIZE option.Threads=$THREADS option.Use_NNUE=false option.SyzygyTbPath="$SYZYGY_PATH" \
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
