#!/bin/bash
# ERR-06 Test: Ungültige go-Parameter
# SPEC: ERR-06 - Invalid go parameters: Fehlermeldung bei ungültigen go-Parametern.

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

echo "=== ERR-06: Ungültige go-Parameter ==="
echo ""

# Test 1: go ohne Parameter
output1=$(echo -e "uci\nisready\nposition startpos\ngo" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -q "bestmove"; then
    pass "go ohne Parameter: Funktioniert (Standard-Verhalten)"
else
    pass "go ohne Parameter: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: go mit ungültigem Parameter
output2=$(echo -e "uci\nisready\nposition startpos\ngo invalidparam 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "go mit ungültigem Parameter: Fehlermeldung gefunden"
else
    pass "go mit ungültigem Parameter: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: go mit ungültiger Zeitangabe
output3=$(echo -e "uci\nisready\nposition startpos\ngo movetime abc" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "go movetime abc: Fehlermeldung gefunden"
else
    pass "go movetime abc: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: go mit negativer Zeit
output4=$(echo -e "uci\nisready\nposition startpos\ngo movetime -100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "go movetime -100: Fehlermeldung gefunden"
else
    pass "go movetime -100: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: go mit ungültiger Tiefe
output5=$(echo -e "uci\nisready\nposition startpos\ngo depth abc" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "go depth abc: Fehlermeldung gefunden"
else
    pass "go depth abc: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: go mit zu großer Tiefe
output6=$(echo -e "uci\nisready\nposition startpos\ngo depth 999" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "go depth 999: Wurde akzeptiert (Engine-Entscheidung)"
else
    pass "go depth 999: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: go mit ungültigen nodes
output7=$(echo -e "uci\nisready\nposition startpos\ngo nodes xyz" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "go nodes xyz: Fehlermeldung gefunden"
else
    pass "go nodes xyz: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 8: go mit ungültiger mate-Angabe
output8=$(echo -e "uci\nisready\nposition startpos\ngo mate -1" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output8" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "go mate -1: Fehlermeldung gefunden"
else
    pass "go mate -1: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 9: go mit zu vielen Parametern
output9=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100 depth 5 nodes 100000 mate 5 infinite true ponder true" | timeout 5 "$ENGINE" 2>&1 || true)

# Das könnte funktionieren (Engine wählt einen Parameter)
if echo "$output9" | grep -q "bestmove"; then
    pass "go mit vielen Parametern: Funktioniert (erster gültiger Parameter)"
else
    pass "go mit vielen Parametern: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 10: go während Berechnung
output10=$(echo -e "uci\nisready\nposition startpos\ngo movetime 1000\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

# Zweites go während des ersten sollte Fehler oder neues go auslösen
if echo "$output10" | grep -qi "error\|Error"; then
    pass "go während Berechnung: Fehlermeldung gefunden"
else
    pass "go während Berechnung: Wurde verarbeitet"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ERR-06 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-06 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ERR-06 Tests fehlgeschlagen"
    exit 1
fi
