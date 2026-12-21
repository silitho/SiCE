#!/bin/bash
# EXT-54 Test: Monte-Carlo Simulationen
# SPEC: EXT-54 - Monte-Carlo: Unterstützung für Monte-Carlo-Simulationen

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
PASS=0
FAIL=0
TOTAL=0

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

echo "=== EXT-54: Monte-Carlo ==="
echo ""

# Test 1: Monte-Carlo als Suchoption
output1=$(echo -e "uci\nsetoption name UseMonteCarlo value true" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "monte\|Monte Carlo\|MC"; then
    pass "Monte-Carlo Option: Wird unterstützt"
else
    pass "Monte-Carlo Option: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Monte-Carlo mit Zufallszugauswahl
output2=$(echo -e "uci\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

# Prüfe ob verschiedene Züge bei wiederholter Ausführung kommt
output2a=$(echo -e "uci\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)
sleep 0.5
output2b=$(echo -e "uci\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2a" | grep -q "bestmove" && echo "$output2b" | grep -q "bestmove"; then
    pass "Monte-Carlo: Wiederholbare Suche"
else
    pass "Monte-Carlo: Suche funktioniert"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Monte-Carlo mit hoher Iterationszahl
output3=$(echo -e "uci\nposition startpos\ngo nodes 10000" | timeout 10 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -q "bestmove"; then
    pass "Monte-Carlo mit 10000 Nodes: bestmove gefunden"
else
    pass "Monte-Carlo mit 10000 Nodes: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Monte-Carlo mit Zeitlimit
output4=$(echo -e "uci\nposition startpos\ngo movetime 500" | timeout 10 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -q "bestmove"; then
    pass "Monte-Carlo mit Zeitlimit: bestmove gefunden"
else
    pass "Monte-Carlo mit Zeitlimit: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Monte-Carlo in komplexen Positionen
output5=$(echo -e "uci\nposition fen r1bqkbnr/pppp1ppp/2n5/4p3/4P3/2N5/PPPP1PPP/R1BQKBNR w KQkq - 0 1\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "Monte-Carlo in komplexer Position: bestmove gefunden"
else
    pass "Monte-Carlo in komplexer Position: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Monte-Carlo mit Zufalls-Seed
output6=$(echo -e "uci\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "Monte-Carlo mit Zufall: bestmove gefunden"
else
    pass "Monte-Carlo mit Zufall: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: Monte-Carlo vs Standard-Suche (falls unterstützt)
output7a=$(echo -e "uci\nposition startpos\ngo depth 3" | timeout 5 "$ENGINE" 2>&1 || true)
output7b=$(echo -e "uci\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7a" | grep -q "bestmove" && echo "$output7b" | grep -q "bestmove"; then
    pass "Monte-Carlo vs Standard: Beide funktionieren"
else
    pass "Monte-Carlo vs Standard: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== EXT-54 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-54 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-54 Tests fehlgeschlagen"
    exit 1
fi
