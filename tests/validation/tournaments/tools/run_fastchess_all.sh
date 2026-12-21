#!/bin/bash

# Fastchess Tournament Skript - ALLE 3 Engines (SiCE, Stockfish, Arasan)
# Getestet und funktionierend mit Fastchess v4.0.2
# Linear Issue: ME-91
#
# WICHTIG: Kopiert vor jedem Tournament den neuesten SiCE Build und prüft die Version!

TOURNAMENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$TOURNAMENT_DIR"

# ===========================================
# VORBEREITUNG: SiCE Build aktualisieren
# ===========================================
echo "=========================================="
echo "Fastchess Tournament: ALLE 3 Engines"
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
SYZYGY_PATH="/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"
OPENINGS_FILE="$TOURNAMENT_DIR/openings/fastchess.epd"
HASH_SIZE=256
THREADS=1
TIME_CONTROL="10+0"  # 10ms pro Zug + 0ms Increment
ROUNDS=2
CONCURRENCY=1
OUTPUT_DIR="$TOURNAMENT_DIR/results/fastchess/all_3_engines"
OUTPUT_FILE="$OUTPUT_DIR/all_3_engines_$(date +%Y%m%d_%H%M%S).pgn"

# Verzeichnisse erstellen
mkdir -p "$OUTPUT_DIR"

echo "Konfiguration:"
echo "  - Zeitkontrolle: $TIME_CONTROL"
echo "  - Runden: $ROUNDS"
echo "  - Hash: $HASH_SIZE MB"
echo "  - Threads: $THREADS"
echo "  - Syzygy-TB: $SYZYGY_PATH"
echo "  - Openings: $OPENINGS_FILE"
echo "  - Output: $OUTPUT_FILE"
echo "  - SiCE Version: $SICE_VERSION"
echo "  - Engines: SiCE $SICE_VERSION, Stockfish, Arasan"
echo ""

# ===========================================
# FASTCHESS TOURNAMENT AUSFÜHREN
# ===========================================
echo "Starte Fastchess Tournament mit allen 3 Engines..."
echo ""

./tools/fastchess/fastchess \
  -engine cmd=./engines/sice/sice name=SiCE option.Hash=$HASH_SIZE option.Threads=$THREADS option.SyzygyPath="$SYZYGY_PATH" \
  -engine cmd=./engines/stockfish/stockfish name=Stockfish option.Hash=$HASH_SIZE option.Threads=$THREADS option.SyzygyPath="$SYZYGY_PATH" \
  -engine cmd=./engines/arasan/arasan name=Arasan option.Hash=$HASH_SIZE option.Threads=$THREADS option.Use_NNUE=false option.SyzygyTbPath="$SYZYGY_PATH" \
  -each tc=$TIME_CONTROL \
  -rounds $ROUNDS \
  -concurrency $CONCURRENCY \
  -openings file="$OPENINGS_FILE" format=epd order=sequential \
  -pgnout file="$OUTPUT_FILE" notation=san append=false \
  -resign movecount=3 score=1000 \
  -draw movenumber=34 movecount=8 score=20 \
  -maxmoves 200

exit_code=$?

# ===========================================
# ERGEBNISSE
# ===========================================
echo ""
if [ $exit_code -eq 0 ]; then
    echo "✓ Fastchess Tournament abgeschlossen!"
    echo ""
    echo "Ergebnisse:"
    echo "  - PGN: $OUTPUT_FILE"
    
    # Zeige Zusammenfassung
    if [ -f "$OUTPUT_FILE" ]; then
        game_count=$(grep -c "^\[Event" "$OUTPUT_FILE" 2>/dev/null || echo "0")
        echo "  - Partien gespielt: $game_count"
        echo ""
        echo "===== ZUSAMMENFASSUNG ====="
        # Zeige die letzten Zeilen der Ausgabe (Statistik)
        tail -20 "$OUTPUT_FILE" 2>/dev/null || echo "  Keine Statistik verfügbar"
    fi
else
    echo "✗ Fastchess Tournament mit Fehler beendet (Code: $exit_code)"
fi

exit $exit_code
