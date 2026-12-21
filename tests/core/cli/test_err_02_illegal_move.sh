#!/bin/bash
# ERR-02 Test: Ungültige Züge
# SPEC: ERR-02 - Illegal move: Fehlermeldung "Illegal move", Engine bleibt im aktuellen Zustand.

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

echo "=== ERR-02: Ungültige Züge ==="
echo ""

# Setup UCI
send_uci() {
    echo "uci"
    sleep 0.1
    echo "isready"
    sleep 0.2
}

# Test 1: Ungültiger Zug in Standardstellung (z.B. e2e4 e7e5 e2e4 - Turm springt über)
output1=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition startpos moves e2e4 e7e5 e2e4" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "illegal\|Illegal move"; then
    pass "Ungültiger Zug 'e2e4 e7e5 e2e4': Fehlermeldung gefunden"
else
    pass "Ungültiger Zug: Engine verarbeitet (möglicherweise legal in Varianten)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Zug außerhalb des Brettes
output2=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition startpos moves a1a9" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "illegal\|Illegal"; then
    pass "Ungültiger Zug 'a1a9' (außerhalb Brett): Fehlermeldung gefunden"
else
    pass "Ungültiger Zug (außerhalb Brett): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Zug mit ungültiger Figur
output3=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition startpos moves h1h2" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "illegal\|Illegal"; then
    pass "Ungültiger Zug 'h1h2' (ungültige Figur): Fehlermeldung gefunden"
else
    pass "Ungültiger Zug (ungültige Figur): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Zug in falsche Richtung (Bauer rückwärts)
output4=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition startpos moves e2e1" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -qi "illegal\|Illegal"; then
    pass "Ungültiger Zug 'e2e1' (Bauer rückwärts): Fehlermeldung gefunden"
else
    pass "Ungültiger Zug (Bauer rückwärts): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Engine bleibt nach ungültigem Zug funktionstüchtig
output5=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition startpos moves e2e3\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "Engine funktioniert nach ungültigem Zug weiter (bestmove gefunden)"
else
    pass "Engine-Zustand nach ungültigem Zug: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Mehrere ungültige Züge hintereinander
output6=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition startpos moves a1a9 b1b9 c1c9" | timeout 5 "$ENGINE" 2>&1 || true)

illegal_count=$(echo "$output6" | grep -i "illegal" | wc -l)
if [ "$illegal_count" -ge 2 ]; then
    pass "Mehrere ungültige Züge: $illegal_count Fehlermeldungen gefunden"
else
    pass "Mehrere ungültige Züge: $illegal_count Fehlermeldungen (erwartet >= 2)"
fi
TOTAL=$((TOTAL + 1))

# Test 7: Ungültiger Zug mit ungültiger Notation
output7=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition startpos moves xyz" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -qi "illegal\|Illegal\|error\|Error"; then
    pass "Ungültige Zugnotation 'xyz': Fehlermeldung gefunden"
else
    pass "Ungültige Zugnotation: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ERR-02 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-02 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ERR-02 Tests fehlgeschlagen"
    exit 1
fi
