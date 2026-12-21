#!/bin/bash
# SiCE - Performance Test: NFR-04 (Taktik-Suite >= 80%)
# SPEC: NFR-04 - Taktik: Anhang C (WAC.epd) wird mit `go movetime 1000` zu mindestens 80% gelöst

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
WAC_FILE="${SICE_WAC_FILE:-$PROJECT_DIR/tests/data/wac.epd}"
TIMEOUT_PER_POSITION=1500  # 1000ms + Puffer

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

if [ ! -f "$WAC_FILE" ]; then
    echo "❌ WAC file not found: $WAC_FILE"
    exit 1
fi

echo "=========================================="
echo "SiCE - NFR-04: WAC.epd Taktik-Test"
echo "=========================================="
echo "WAC-Datei: $WAC_FILE"
echo "Zeit pro Position: ${TIMEOUT_PER_POSITION}ms"
echo ""

# Zähle Gesamtzahl der Positionen
TOTAL_POSITIONS=$(grep -c "^" "$WAC_FILE" 2>/dev/null || echo "0")
PASSED=0
FAILED=0
SKIPPED=0

if [ "$TOTAL_POSITIONS" -eq 0 ]; then
    echo "❌ FAIL: Keine Positionen in WAC-Datei gefunden"
    exit 1
fi

echo "Teste $TOTAL_POSITIONS Positionen..."
echo ""

# Führe den epd-Test aus
# Format: wac.epd enthält Zeilen wie: "fen bm move; id ..."
# Der Test modus erwartet: epd <file> <time_per_position>
# und gibt aus: X/Y: bm <move> played <move> ok/FAIL

output=$(cd "$PROJECT_DIR" && timeout 600 "$ENGINE" epd "$WAC_FILE" 1000 2>&1)

# Zähle ok und FAIL
OK_COUNT=$(echo "$output" | grep -c " ok$" 2>/dev/null || echo "0")
FAIL_COUNT=$(echo "$output" | grep -c " FAIL$" 2>/dev/null || echo "0")
SKIP_COUNT=$((TOTAL_POSITIONS - OK_COUNT - FAIL_COUNT))

# Berechne Prozent
if [ "$TOTAL_POSITIONS" -gt 0 ]; then
    PERCENTAGE=$((OK_COUNT * 100 / TOTAL_POSITIONS))
else
    PERCENTAGE=0
fi

echo "=========================================="
echo "Ergebnisse:"
echo "=========================================="
echo "Gesamt:   $TOTAL_POSITIONS Positionen"
echo "Bestanden: $OK_COUNT (${PERCENTAGE}%)"
echo "Fehlgeschlagen: $FAIL_COUNT"
echo "Übersprungen: $SKIP_COUNT"
echo ""

# Prüfe NFR-04: mindestens 80%
if [ "$PERCENTAGE" -ge 80 ]; then
    echo "✅ PASS: NFR-04 - Taktik-Suite: ${PERCENTAGE}% >= 80%"
    exit 0
else
    echo "❌ FAIL: NFR-04 - Taktik-Suite: ${PERCENTAGE}% < 80%"
    echo ""
    echo "Erste 10 Fehlschläge:"
    echo "$output" | grep " FAIL" | head -10
    exit 1
fi
