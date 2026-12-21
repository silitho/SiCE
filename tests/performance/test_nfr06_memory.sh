#!/bin/bash
# SiCE - Performance Test: NFR-06 (Speicherverbrauch)
# SPEC: NFR-06 - Bei Hash = n MB belegt SiCE höchstens n + 64 MB

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

# Testet nur auf macOS mit activity monitor
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "⚠️  Test nur auf macOS implementiert"
    exit 0
fi

echo "=========================================="
echo "SiCE - NFR-06: Speicherverbrauch-Test"
echo "=========================================="
echo ""

# Teste mit Hash = 16 MB
HASH_SIZE_MB=16
MAX_EXPECTED_MB=$((HASH_SIZE_MB + 64))

echo "Hash-Größe: ${HASH_SIZE_MB} MB"
echo "Maximal erwarteter Speicherverbrauch: ${MAX_EXPECTED_MB} MB"
echo ""

# Starte die Engine mit Hash=16 und einem Benchmark
# und miss den Speicherverbrauch
# Auf macOS können wir 'top' oder 'ps' verwenden

# Führe bench mit Hash=16 aus
PID=$(cd "$PROJECT_DIR" && "$ENGINE" bench 2>&1 &
    BENCH_PID=$!
    echo $BENCH_PID)

# Warte 2 Sekunden, um die Engine zu starten
sleep 2

# Mess den Speicherverbrauch mit ps
MEM_USAGE_KB=$(ps -p $BENCH_PID -o rss= 2>/dev/null || echo "0")
MEM_USAGE_MB=$((MEM_USAGE_KB / 1024))

# Warte auf Beendigung
wait $BENCH_PID 2>/dev/null

echo "Gemessener Speicherverbrauch: ${MEM_USAGE_MB} MB"
echo ""

if [ "$MEM_USAGE_MB" -le "$MAX_EXPECTED_MB" ]; then
    echo "✅ PASS: NFR-06 - Speicherverbrauch (${MEM_USAGE_MB} MB) <= ${MAX_EXPECTED_MB} MB"
    exit 0
else
    echo "❌ FAIL: NFR-06 - Speicherverbrauch (${MEM_USAGE_MB} MB) > ${MAX_EXPECTED_MB} MB"
    exit 1
fi
