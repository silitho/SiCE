#!/bin/bash

# SiCE vs Stockfish & Arasan - Volles Tournament mit Logs und Statistiken
# Linear Issue: ME-91
#
# Projekt-Root: /Users/michael_erdmann/Projekte/SiCE/
# Tournament-Verzeichnis: /Users/michael_erdmann/Projekte/SiCE/tests/tournaments/

TOURNAMENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Verzeichnisse erstellen
mkdir -p "$TOURNAMENT_DIR/results/banksia"
mkdir -p "$TOURNAMENT_DIR/results/fastchess"
mkdir -p "$TOURNAMENT_DIR/logs"

# Syzygy-TB Pfad
SYZYGY_PATH="/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"
OPENINGS_FILE="$TOURNAMENT_DIR/openings/diverse_openings.pgn"

echo "=========================================="
echo "SiCE vs Stockfish & Arasan - Volles Tournament"
echo "Linear Issue: ME-91"
echo "=========================================="
echo ""

# Funktion zum Ausführen von Banksia
run_banksia() {
    echo "=========================================="
    echo "Starte Banksia Tournament"
    echo "=========================================="
    echo ""
    
    cd "$TOURNAMENT_DIR"
    
    # tournament.json mit banksia erstellen
    ./banksia/banksia -u -d ./engines/ -yes > /dev/null 2>&1
    
    # Banksia mit JSON-Konfiguration starten
    ./banksia/banksia \
      -t config/banksia/sice_vs_stockfish.json \
      -yes
    
    echo ""
    echo "Banksia Tournament abgeschlossen!"
    echo "Ergebnisse:"
    echo "  - PGN: ./results/banksia/*.pgn"
    echo "  - HTML: ./results/banksia/index.html"
    echo "  - JSON: ./results/banksia/results.json"
    echo "  - Engine-Logs: ./results/banksia_engine_logs.txt"
    echo ""
}

# Funktion zum Ausführen von Fastchess
run_fastchess() {
    echo "=========================================="
    echo "Starte Fastchess Tournament"
    echo "=========================================="
    echo ""
    
    cd "$TOURNAMENT_DIR"
    
    ./fastchess/fastchess \
      -t config/fastchess/sice_vs_stockfish.json
    
    echo ""
    echo "Fastchess Tournament abgeschlossen!"
    echo "Ergebnisse:"
    echo "  - PGN: ./results/fastchess/*.pgn"
    echo "  - HTML: ./results/fastchess/index.html (falls generiert)"
    echo "  - JSON: ./results/fastchess/results.json"
    echo ""
}

# Funktion zum Ausführen beider Tournaments
run_both() {
    run_banksia
    run_fastchess
}

# Funktion zum Testen der Konfiguration
verify_config() {
    echo "=========================================="
    echo "Verifiziere Konfiguration"
    echo "=========================================="
    echo ""
    
    cd "$TOURNAMENT_DIR"
    
    # Prüfen ob Engines existieren
    echo "Prüfe Engines..."
    if [ -x "./engines/sice/sice" ]; then
        echo "  ✓ SiCE"
    else
        echo "  ✗ SiCE FEHLT"
        return 1
    fi
    
    if [ -x "./engines/stockfish/stockfish" ]; then
        echo "  ✓ Stockfish"
    else
        echo "  ✗ Stockfish FEHLT"
        return 1
    fi
    
    # Prüfen ob Eröffnungsbuch existiert
    echo ""
    echo "Prüfe Eröffnungsbuch..."
    if [ -f "$OPENINGS_FILE" ]; then
        echo "  ✓ diverse_openings.pgn"
    else
        echo "  ✗ Eröffnungsbuch FEHLT"
        return 1
    fi
    
    # Prüfen ob Syzygy-TB existieren
    echo ""
    echo "Prüfe Syzygy-TB..."
    if [ -d "$SYZYGY_PATH" ]; then
        echo "  ✓ Syzygy-TB Pfad: $SYZYGY_PATH"
    else
        echo "  ✗ Syzygy-TB FEHLT"
        return 1
    fi
    
    # Prüfen ob Tournament-Manager existieren
    echo ""
    echo "Prüfe Tournament-Manager..."
    if [ -x "./banksia/banksia" ]; then
        echo "  ✓ Banksia"
    else
        echo "  ✗ Banksia FEHLT"
        return 1
    fi
    
    if [ -x "./fastchess/fastchess" ]; then
        echo "  ✓ Fastchess"
    else
        echo "  ✗ Fastchess FEHLT"
        return 1
    fi
    
    # Prüfen ob Konfigurationen existieren
    echo ""
    echo "Prüfe Konfigurationen..."
    if [ -f "./config/banksia/sice_vs_stockfish.json" ]; then
        echo "  ✓ Banksia-Konfiguration"
    else
        echo "  ✗ Banksia-Konfiguration FEHLT"
        return 1
    fi
    
    if [ -f "./config/fastchess/sice_vs_stockfish.json" ]; then
        echo "  ✓ Fastchess-Konfiguration"
    else
        echo "  ✗ Fastchess-Konfiguration FEHLT"
        return 1
    fi
    
    echo ""
    echo "✓ Alle Voraussetzungen erfüllt!"
    return 0
}

# Hauptmenü
main() {
    echo ""
    
    verify_config
    if [ $? -ne 0 ]; then
        echo "Bitte installieren Sie die fehlenden Komponenten."
        exit 1
    fi
    
    echo "Wählen Sie eine Option:"
    echo ""
    echo "1. Banksia Tournament ausführen"
    echo "2. Fastchess Tournament ausführen"
    echo "3. Beide Tournaments ausführen"
    echo "4. Konfiguration prüfen"
    echo "5. Beenden"
    echo ""
    
    read -r -p "Option: " option
    echo ""
    
    case $option in
        1)
            run_banksia
            ;;
        2)
            run_fastchess
            ;;
        3)
            run_both
            ;;
        4)
            verify_config
            ;;
        5)
            echo "Auf Wiedersehen!"
            exit 0
            ;;
        *)
            echo "Ungültige Option. Bitte wählen Sie 1-5."
            main
            ;;
    esac
    
    main
}

main
