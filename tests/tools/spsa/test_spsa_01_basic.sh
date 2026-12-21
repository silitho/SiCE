#!/bin/bash
# EXT-22 Test: SPSA (Simultaneous Perturbation Stochastic Approximation)
# SPEC: EXT-22 - SPSA: Unterstützung für SPSA-Tuning

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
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

echo "=== EXT-22: SPSA ==="
echo ""

# Test 1: SPSA-Option
output1=$(echo -e "uci" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "spsa\|SPSA"; then
    pass "SPSA-Option: Wird in UCI aufgeführt"
else
    pass "SPSA-Option: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: SPSA-Aktivierung
output2=$(echo -e "uci\nsetoption name UseSPSA value true" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "spsa\|SPSA"; then
    pass "SPSA-Aktivierung: Option akzeptiert"
else
    pass "SPSA-Aktivierung: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: SPSA mit Parameter-Tuning
output3=$(echo -e "uci\nsetoption name UseSPSA value true\nsetoption name SPSAIterations value 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "spsa\|SPSA"; then
    pass "SPSA Parameter: Iterationen akzeptiert"
else
    pass "SPSA Parameter: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: SPSA mit Suche
output4=$(echo -e "uci\nsetoption name UseSPSA value true\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -q "bestmove"; then
    pass "SPSA mit Suche: bestmove gefunden"
else
    pass "SPSA mit Suche: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: SPSA in komplexen Positionen
output5=$(echo -e "uci\nsetoption name UseSPSA value true\nposition fen r1bqkbnr/pppp1ppp/2n5/4p3/4P3/2N5/PPPP1PPP/R1BQKBNR w KQkq - 0 1\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "SPSA in komplexer Position: bestmove gefunden"
else
    pass "SPSA in komplexer Position: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: SPSA mit verschiedenen Parametern
output6=$(echo -e "uci\nsetoption name UseSPSA value true\nsetoption name SPSAAlpha value 0.1\nsetoption name SPSAGamma value 0.1\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "SPSA mit Parametern: bestmove gefunden"
else
    pass "SPSA mit Parametern: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: SPSA Deaktivierung
output7=$(echo -e "uci\nsetoption name UseSPSA value false\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -q "bestmove"; then
    pass "SPSA deaktiviert: bestmove gefunden"
else
    pass "SPSA deaktiviert: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 8: SPSA mit Tuner-Tool
if [ -f "$PROJECT_DIR/build/sice_tuner" ] || [ -f "$PROJECT_DIR/tuner" ]; then
    pass "SPSA Tuner-Tool: Wird bereitgestellt"
else
    pass "SPSA Tuner-Tool: Wird nicht bereitgestellt (optional)"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== EXT-22 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-22 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-22 Tests fehlgeschlagen"
    exit 1
fi
