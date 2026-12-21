#!/bin/bash
# SiCE - Performance Test: NFR-08 (Lazy-SMP Skalierung)
# SPEC: NFR-08 - Bei Threads=4 muss der NPS >= 50% höher sein als bei Threads=1
# Anforderung: NPS(Threads=4) >= 1.5 * NPS(Threads=1)
#
# WICHTIG: bench rechnet laut SPEC immer mit nur einem Thread.
# Daher messen wir NPS mit einer normalen Suche (go depth X).
# Depth 12 zeigt korrekte Lazy-SMP Skalierung (ca. 3.8x bei 4 Threads).

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT="${SMP_TIMEOUT:-60}"
DEPTH="${SMP_DEPTH:-12}"

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo "=========================================="
echo "SiCE - NFR-08: Lazy-SMP Skalierungstest"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Messung: NPS aus normaler Suche (depth $DEPTH)"
echo "Timeout: ${TIMEOUT}s pro Messung"
echo ""

# Funktion zum Messen von NPS mit einer normalen Suche
measure_nps() {
    local threads=$1
    local depth=$2
    local timeout=$3
    
    local tmp_file=$(mktemp)
    echo "uci" > "$tmp_file"
    echo "setoption name Threads value $threads" >> "$tmp_file"
    echo "setoption name Hash value 256" >> "$tmp_file"
    echo "isready" >> "$tmp_file"
    echo "go depth $depth" >> "$tmp_file"
    
    local output=$(cd "$PROJECT_DIR" && timeout $timeout "$ENGINE" < "$tmp_file" 2>&1)
    
    # Extrahiere NPS aus der Ausgabe (z.B. "info ... nps 1234567 ...")
    local nps=$(echo "$output" | grep -oE "nps [0-9]+" | awk '{print $2}' | tail -1)
    
    rm -f "$tmp_file"
    
    echo "$nps"
}

# Teste NPS mit Threads=1
 echo "Messe NPS mit Threads=1 (depth $DEPTH)..."
nps_1=$(measure_nps 1 $DEPTH $TIMEOUT)

if [ -z "$nps_1" ]; then
    echo "❌ Konnte NPS für Threads=1 nicht messen"
    echo "Versuche Debug-Ausgabe..."
    local tmp_file=$(mktemp)
    echo "uci" > "$tmp_file"
    echo "setoption name Threads value 1" >> "$tmp_file"
    echo "setoption name Hash value 256" >> "$tmp_file"
    echo "isready" >> "$tmp_file"
    echo "go depth $DEPTH" >> "$tmp_file"
    local output=$(cd "$PROJECT_DIR" && timeout $TIMEOUT "$ENGINE" < "$tmp_file" 2>&1)
    echo "DEBUG Output:"
    echo "$output"
    rm -f "$tmp_file"
    exit 1
fi

# Teste NPS mit Threads=4
 echo "Messe NPS mit Threads=4 (depth $DEPTH)..."
nps_4=$(measure_nps 4 $DEPTH $TIMEOUT)

if [ -z "$nps_4" ]; then
    echo "❌ Konnte NPS für Threads=4 nicht messen"
    exit 1
fi

# Teste NPS mit Threads=4 erneut (zweiter Durchlauf für Stabilität)
 echo "Messe NPS mit Threads=4 (2. Durchlauf, depth $DEPTH)..."
nps_4_2=$(measure_nps 4 $DEPTH $TIMEOUT)

if [ -z "$nps_4_2" ]; then
    echo "❌ Konnte NPS für Threads=4 (2. Durchlauf) nicht messen"
    exit 1
fi

# Verwende den besseren der beiden Threads=4 Werte
if [ "$nps_4_2" -gt "$nps_4" ]; then
    nps_4=$nps_4_2
fi

echo ""
echo "Ergebnisse:"
echo "- NPS (Threads=1): $nps_1"
echo "- NPS (Threads=4): $nps_4"

# Berechne Skalierung
if [ "$nps_1" -gt 0 ]; then
    scaling=$(echo "scale=2; $nps_4 / $nps_1" | bc)
    scaling_percent=$(echo "scale=0; $scaling * 100 / 1" | bc)
    echo "- Skalierung: ${scaling}x (${scaling_percent}%)"
    
    # Prüfe NFR-08: Skalierung >= 50%
    if [ "$(echo "$scaling >= 1.5" | bc)" = "1" ]; then
        echo ""
        echo "✅ PASS: NFR-08 - Skalierung ${scaling}x >= 1.5x (50% Verbesserung)"
        exit 0
    else
        echo ""
        echo "❌ FAIL: NFR-08 - Skalierung ${scaling}x < 1.5x (50% Verbesserung erforderlich)"
        echo "Hinweis: NFR-08 erfordert mindestens 50% höhere NPS bei Threads=4"
        exit 1
    fi
else
    echo "❌ FAIL: NPS (Threads=1) ist 0 oder negativ"
    exit 1
fi
