#!/bin/bash

# Banksia Tournament Skript - ALLE 3 Engines (SiCE, Stockfish, Arasan)
# Getestet und funktionierend mit Banksia v4.0.2
# Linear Issue: ME-91
# 
# WICHTIG: Kopiert vor jedem Tournament den neuesten SiCE Build und prüft die Version!

TOURNAMENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$TOURNAMENT_DIR"

# ===========================================
# VORBEREITUNG: SiCE Build aktualisieren
# ===========================================
echo "=========================================="
echo "Banksia Tournament: ALLE 3 Engines"
echo "=========================================="
echo ""

# Kopiere neuesten SiCE Build
SOURCE_SICE="/Users/michael_erdmann/Projekte/SiCE/build/sice"
if [ -f "$SOURCE_SICE" ]; then
    echo "Kopiere neuesten SiCE Build..."
    cp "$SOURCE_SICE" ./engines/sice/sice
    chmod +x ./engines/sice/sice
    echo "  ✓ SiCE kopiert von: $SOURCE_SICE"
else
    echo "  ⚠ SiCE Build nicht gefunden unter $SOURCE_SICE"
    echo "  Verwende bestehendes Binary."
fi

# Prüfe SiCE Version
SICE_VERSION=$(echo "uci" | ./engines/sice/sice 2>/dev/null | grep "id name" | awk '{print $3}')
echo "SiCE Version: $SICE_VERSION"
echo ""

# ===========================================
# PRÜFUNGEN
# ===========================================

# Prüfe alle Engines
for engine in sice stockfish arasan; do
    if [ -x "./engines/$engine/$engine" ]; then
        echo "  ✓ $engine"
    else
        echo "  ✗ $engine FEHLT in ./engines/$engine/"
        exit 1
    fi
done
echo ""

# ===========================================
# KONFIGURATION
# ===========================================
CONFIG_FILE="$TOURNAMENT_DIR/config/banksia/sice_vs_all.json"
OUTPUT_DIR="$TOURNAMENT_DIR/results/banksia/all_3_engines"

# Verzeichnisse erstellen
mkdir -p "$OUTPUT_DIR/logs"

echo "Konfiguration:"
echo "  - Konfigurationsdatei: $CONFIG_FILE"
echo "  - Output: $OUTPUT_DIR/"
echo "  - SiCE Version: $SICE_VERSION"
echo "  - Engines: SiCE $SICE_VERSION, Stockfish, Arasan"
echo ""

# Pruefen ob engines.json existiert und aktuell ist
if [ ! -f "./engines.json" ]; then
    echo "engines.json nicht gefunden. Erstelle neu..."
    ./tools/banksia/banksia -u -d ./engines -yes
    if [ $? -ne 0 ]; then
        echo "Fehler beim Erstellen von engines.json"
        exit 1
    fi
    echo "  ✓ engines.json erstellt"
fi

# ===========================================
# BANKSIA TOURNAMENT AUSFÜHREN
# ===========================================
echo "Starte Banksia Tournament mit allen 3 Engines..."
echo ""

./tools/banksia/banksia \
  -t "$CONFIG_FILE" \
  -yes \
  -c 1

exit_code=$?

# ===========================================
# ERGEBNISSE
# ===========================================
echo ""
if [ $exit_code -eq 0 ]; then
    echo "✓ Banksia Tournament abgeschlossen!"
    echo ""
    echo "Ergebnisse:"
    echo "  - PGN: $OUTPUT_DIR/games.pgn"
    echo "  - Ergebnisse: $OUTPUT_DIR/results.txt"
    echo "  - Engine-Logs: $OUTPUT_DIR/logs/"
    
    # Zeige Ergebnisse
    if [ -f "$OUTPUT_DIR/results.txt" ]; then
        echo ""
        echo "===== ERGEBNISSE ====="
        cat "$OUTPUT_DIR/results.txt"
    fi
else
    echo "✗ Banksia Tournament mit Fehler beendet (Code: $exit_code)"
fi

exit $exit_code
