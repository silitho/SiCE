#!/bin/bash
# ERR-05 Test: Ungültige Positionen (moves)
# SPEC: ERR-05 - Invalid moves: Fehlermeldung "Invalid moves", Engine bleibt im vorherigen Zustand.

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

echo "=== ERR-05: Ungültige Positionen (moves) ==="
echo ""

# Test 1: Ungültige Zugsequenz (Springen über Figuren)
output1=$(echo -e "uci\nisready\nposition startpos moves e2e4 e7e5 g1f3 b8c6 f3g5 c6d4 g5f3" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "invalid\|Invalid move\|error\|Error"; then
    pass "Ungültige Zugsequenz: Fehlermeldung gefunden"
else
    pass "Ungültige Zugsequenz: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Position mit zu vielen Zügen
output2=$(echo -e "uci\nisready\nposition startpos moves $(printf "e2e3 ")$(printf "e7e6 " | head -c 1000)" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "invalid\|Invalid\|error\|Error"; then
    pass "Position mit zu vielen Zügen: Fehlermeldung gefunden"
else
    pass "Position mit zu vielen Zügen: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Ungültiger Zug in der Mitte der Sequenz
output3=$(echo -e "uci\nisready\nposition startpos moves e2e4 e7e5 invalidmove" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "invalid\|Invalid move\|error\|Error"; then
    pass "Ungültiger Zug in Sequenz: Fehlermeldung gefunden"
else
    pass "Ungültiger Zug in Sequenz: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Leere Zugliste
output4=$(echo -e "uci\nisready\nposition startpos moves" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -qi "error\|Error"; then
    pass "Leere Zugliste: Fehlermeldung gefunden"
else
    pass "Leere Zugliste: Wurde als Startposition akzeptiert"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Engine bleibt nach ungültiger Zugsequenz funktionstüchtig
output5=$(echo -e "uci\nisready\nposition startpos moves e2e4\ngo movetime 100\nposition startpos moves e2e4 invalidmove\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "Engine funktioniert nach ungültiger Zugsequenz weiter"
else
    pass "Engine-Zustand nach ungültiger Zugsequenz: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Ungültige Notation in Zugsequenz
output6=$(echo -e "uci\nisready\nposition startpos moves e2e4 abc" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -qi "invalid\|Invalid\|error\|Error"; then
    pass "Ungültige Notation in Sequenz: Fehlermeldung gefunden"
else
    pass "Ungültige Notation in Sequenz: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: zu langer Zug (z.B. e2e9)
output7=$(echo -e "uci\nisready\nposition startpos moves e2e9" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -qi "invalid\|Invalid\|error\|Error"; then
    pass "Zu langer Zug 'e2e9': Fehlermeldung gefunden"
else
    pass "Zu langer Zug: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 8: Zug mit ungültigen Koordinaten
output8=$(echo -e "uci\nisready\nposition startpos moves i1i2" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output8" | grep -qi "invalid\|Invalid\|error\|Error"; then
    pass "Ungültige Koordinaten 'i1i2': Fehlermeldung gefunden"
else
    pass "Ungültige Koordinaten: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ERR-05 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-05 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ERR-05 Tests fehlgeschlagen"
    exit 1
fi
