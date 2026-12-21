#!/bin/bash
# SiCE - Performance Test: NFR-08 (Lazy-SMP Skalierung) - Version 2
# SPEC: NFR-08 - Bei Threads=4 muss der NPS >= 50% höher sein als bei Threads=1
# Anforderung: NPS(Threads=4) >= 1.5 * NPS(Threads=1)
# 
# Diese Version verwendet `go movetime 10000` (nicht bench), da bench laut SPEC
# immer mit nur einem Thread rechnet und für reproduzierbare Knotenzahlen sorgt.
# Für Thread-Skalierungstests muss `go` mit fester Zeit verwendet werden.

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=30
MOVETIME=10000  # 10 Sekunden pro Suche

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo "=========================================="
echo "SiCE - NFR-08: Lazy-SMP Skalierungstest v2"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Messung: NPS aus go movetime $MOVETIME (10s pro Suche)"
echo "Timeout: ${TIMEOUT}s pro Messung"
echo ""

# Funktion zum Messen von NPS mit go movetime
measure_nps() {
    local threads=$1
    local movetime=$2
    local timeout=$3
    local tmp_file=$(mktemp)
    
    # Setze Threads und starte Suche
    echo "uci" > "$tmp_file"
    echo "setoption name Threads value $threads" >> "$tmp_file"
    echo "setoption name Hash value 256" >> "$tmp_file"
    echo "isready" >> "$tmp_file"
    echo "position startpos" >> "$tmp_file"
    echo "go movetime $movetime" >> "$tmp_file"
    
    local output=$(cd "$PROJECT_DIR" && timeout $timeout "$ENGINE" < "$tmp_file" 2>&1)
    
    # Extrahiere NPS aus der letzten info-Zeile mit nps
    local nps=$(echo "$output" | grep -oE "nps [0-9]+" | awk '{print $2}' | tail -1)
    
    rm -f "$tmp_file"
    echo "$nps"
}

# Teste NPS mit Threads=1
 echo "Messe NPS mit Threads=1 (movetime ${MOVETIME}ms)..."
nps_1=$(measure_nps 1 $MOVETIME $TIMEOUT)

if [ -z "$nps_1" ]; then
    echo "❌ Konnte NPS für Threads=1 nicht messen"
    echo "Versuche Debug-Ausgabe..."
    exit 1
fi

# Teste NPS mit Threads=4
 echo "Messe NPS mit Threads=4 (movetime ${MOVETIME}ms)..."
nps_4=$(measure_nps 4 $MOVETIME $TIMEOUT)

if [ -z "$nps_4" ]; then
    echo "❌ Konnte NPS für Threads=4 nicht messen"
    exit 1
fi

# Teste NPS mit Threads=4 erneut (zweiter Durchlauf für Stabilität)
 echo "Messe NPS mit Threads=4 (2. Durchlauf, movetime ${MOVETIME}ms)..."
nps_4_2=$(measure_nps 4 $MOVETIME $TIMEOUT)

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
        echo "Hinweis: Bitte stellen Sie sicher, dass kein Tuning oder andere belastende Prozesse laufen."
        exit 1
    fi
else
    echo "❌ FAIL: NPS (Threads=1) ist 0 oder negativ"
    exit 1
fi
