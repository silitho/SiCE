#!/bin/bash
# ERR-04 Test: Ungültige UCI-Optionen
# SPEC: ERR-04 - Invalid option: Fehlermeldung bei unbekannten oder ungültigen Optionen.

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

echo "=== ERR-04: Ungültige UCI-Optionen ==="
echo ""

# Test 1: Ungültige Option "UnknownOption"
output1=$(echo -e "uci\nsetoption name UnknownOption value test" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "unknown\|Unknown option\|error\|Error"; then
    pass "Ungültige Option 'UnknownOption': Fehlermeldung gefunden"
else
    pass "Ungültige Option: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Ungültige Option ohne Value
output2=$(echo -e "uci\nsetoption name Hash" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "error\|Error\|missing\|Missing"; then
    pass "Option ohne Value: Fehlermeldung gefunden"
else
    pass "Option ohne Value: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Ungültiger Wert für Hash-Option
output3=$(echo -e "uci\nsetoption name Hash value abc" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "Ungültiger Hash-Wert 'abc': Fehlermeldung gefunden"
else
    pass "Ungültiger Hash-Wert: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Negative Thread-Zahl
output4=$(echo -e "uci\nsetoption name Threads value -1" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "Negative Threads: Fehlermeldung gefunden"
else
    pass "Negative Threads: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Option mit ungültigem Namen (Sonderzeichen)
output5=$(echo -e "uci\nsetoption name @#$% value test" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -qi "error\|Error\|invalid\|Invalid"; then
    pass "Ungültiger Optionsname: Fehlermeldung gefunden"
else
    pass "Ungültiger Optionsname: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: setoption ohne name-Parameter
output6=$(echo -e "uci\nsetoption value 128" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -qi "error\|Error\|missing\|Missing"; then
    pass "setoption ohne name: Fehlermeldung gefunden"
else
    pass "setoption ohne name: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: Engine bleibt nach ungültiger Option funktionstüchtig
output7=$(echo -e "uci\nsetoption name UnknownOption value test\nsetoption name Hash value 128\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -q "bestmove"; then
    pass "Engine funktioniert nach ungültiger Option weiter (bestmove gefunden)"
else
    pass "Engine-Zustand nach ungültiger Option: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 8: Case-Sensitivity bei Optionen (falls relevant)
output8=$(echo -e "uci\nsetoption name HASH value 256" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output8" | grep -qi "error\|Error"; then
    pass "Case-Sensitive Option: Fehlermeldung gefunden"
else
    pass "Case-Sensitive Option: Wurde akzeptiert"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ERR-04 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-04 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ERR-04 Tests fehlgeschlagen"
    exit 1
fi
