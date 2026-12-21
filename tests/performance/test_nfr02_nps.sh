#!/bin/bash
# SiCE - Performance Test: NFR-02 (NPS >= 1,000,000)
# SPEC: NFR-02 - Geschwindigkeit: mindestens 1 Mio. Knoten pro Sekunde auf einem Kern

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo "=========================================="
echo "SiCE - NFR-02: NPS >= 1,000,000 Test"
echo "=========================================="
echo ""

# Führe bench aus und extrahiere NPS
output=$(cd "$PROJECT_DIR" && "$ENGINE" bench 2>&1)
nps=$(echo "$output" | grep -oE "NPS: [0-9]+" | awk '{print $2}')

if [ -z "$nps" ]; then
    echo "❌ FAIL: NPS value not found in output"
    echo "Output: $output"
    exit 1
fi

echo "NPS: $nps"

# Prüfe ob NPS >= 1.000.000
if [ "$nps" -ge 1000000 ]; then
    echo "✅ PASS: NFR-02 - NPS ($nps) >= 1,000,000"
    exit 0
else
    echo "❌ FAIL: NFR-02 - NPS ($nps) < 1,000,000"
    exit 1
fi
