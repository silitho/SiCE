#!/bin/bash

# Skript zum Kopieren des aktuellen SiCE Builds
# Wird vor jedem Tournament automatisch ausgeführt
#
# Projekt-Root: /Users/michael_erdmann/Projekte/SiCE/
# Tournament-Verzeichnis: /Users/michael_erdmann/Projekte/SiCE/tests/tournaments/

TOURNAMENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SICE_ENGINE="$TOURNAMENT_DIR/engines/sice/sice"

# Absolute Pfade für mehr Klarheit
PROJECT_ROOT="/Users/michael_erdmann/Projekte/SiCE"

echo "Suche aktuellen SiCE Build in $PROJECT_ROOT..."

# Mögliche Build-Standorte (in Reihenfolge der Priorität)
BUILD_PATHS=(
    "$PROJECT_ROOT/build/sice"
    "$PROJECT_ROOT/build/Release/sice"
    "$PROJECT_ROOT/build/Debug/sice"
    "$PROJECT_ROOT/SiCE"
)

SOURCE=""
for path in "${BUILD_PATHS[@]}"; do
    if [ -f "$path" ] && [ -x "$path" ]; then
        SOURCE="$path"
        break
    fi
done

if [ -z "$SOURCE" ]; then
    echo "❌ SiCE Build nicht gefunden!"
    echo ""
    echo "Gesucht in:"
    for path in "${BUILD_PATHS[@]}"; do
        echo "  - $path"
    done
    echo ""
    echo "Bitte bauen Sie SiCE zuerst:"
    echo "  cd $PROJECT_ROOT"
    echo "  cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release"
    echo ""
    echo "Die Binary wird dann in $PROJECT_ROOT/build/sice gespeichert."
    exit 1
fi

echo "✓ Gefunden: $SOURCE"

# Zielverzeichnis erstellen, falls nicht vorhanden
mkdir -p "$TOURNAMENT_DIR/engines/sice"

cp "$SOURCE" "$SICE_ENGINE"
chmod +x "$SICE_ENGINE"
echo "✓ Kopiert nach: $SICE_ENGINE"
echo ""
echo "SiCE Build ist jetzt aktuell und bereit für Tournaments."
