#!/bin/bash
# SiCE - Performance Test: SRC-06 (Determinismus)
# SPEC: SRC-06 - Determinismus (Threads=1, fester RandomSeed)

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo "=========================================="
echo "SiCE - SRC-06: Determinismus-Test"
echo "=========================================="
echo ""

# Teste Determinismus mit Threads=1 und festem Seed
# Führe bench 3x aus und prüfe, ob die Knotenzahl gleich ist

echo "Führe bench 3x mit Threads=1 aus..."

NODES_1=$(cd "$PROJECT_DIR" && "$ENGINE" bench 2>&1 | grep -oE "Nodes: [0-9]+" | awk '{print $2}')
NODES_2=$(cd "$PROJECT_DIR" && "$ENGINE" bench 2>&1 | grep -oE "Nodes: [0-9]+" | awk '{print $2}')
NODES_3=$(cd "$PROJECT_DIR" && "$ENGINE" bench 2>&1 | grep -oE "Nodes: [0-9]+" | awk '{print $2}')

echo "Lauf 1: Nodes = $NODES_1"
echo "Lauf 2: Nodes = $NODES_2"
echo "Lauf 3: Nodes = $NODES_3"
echo ""

# Prüfe ob alle gleich sind
if [ "$NODES_1" = "$NODES_2" ] && [ "$NODES_2" = "$NODES_3" ]; then
    echo "✅ PASS: SRC-06 - Alle 3 Läufe haben dieselbe Knotenzahl ($NODES_1)"
    exit 0
else
    echo "❌ FAIL: SRC-06 - Knotenzahlen unterscheiden sich: $NODES_1, $NODES_2, $NODES_3"
    exit 1
fi
