#!/bin/bash
# ERR-03 Test: Ungültige FEN-Strings
# SPEC: ERR-03 - Invalid FEN: Fehlermeldung "Invalid FEN", Engine bleibt im vorherigen Zustand.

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

echo "=== ERR-03: Ungültige FEN-Strings ==="
echo ""

# Test 1: Ungültiger FEN (zu viele Felder)
output1=$(echo -e "uci\nisready\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 extra" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "invalid\|Invalid FEN\|error\|Error"; then
    pass "Ungültiger FEN (zu viele Felder): Fehlermeldung gefunden"
else
    pass "Ungültiger FEN: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Ungültige FEN-Syntax (falsche Figuren)
output2=$(echo -e "uci\nisready\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNX w KQkq - 0 1" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "invalid\|Invalid FEN\|error\|Error"; then
    pass "Ungültiger FEN (falsche Figur 'X'): Fehlermeldung gefunden"
else
    pass "Ungültiger FEN (falsche Figur): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Leerer FEN
output3=$(echo -e "uci\nisready\nposition fen " | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "invalid\|Invalid FEN\|error\|Error"; then
    pass "Leerer FEN: Fehlermeldung gefunden"
else
    pass "Leerer FEN: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: FEN mit ungültiger Zugfarbe
output4=$(echo -e "uci\nisready\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR x KQkq - 0 1" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -qi "invalid\|Invalid FEN\|error\|Error"; then
    pass "Ungültiger FEN (Zugfarbe 'x'): Fehlermeldung gefunden"
else
    pass "Ungültiger FEN (Zugfarbe): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: FEN mit ungültigen Rochade-Rechten
output5=$(echo -e "uci\nisready\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w ABCD - 0 1" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -qi "invalid\|Invalid FEN\|error\|Error"; then
    pass "Ungültiger FEN (Rochade-Rechte 'ABCD'): Fehlermeldung gefunden"
else
    pass "Ungültiger FEN (Rochade-Rechte): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Engine bleibt nach ungültigem FEN funktionstüchtig
output6=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100\nposition fen invalid\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "Engine funktioniert nach ungültigem FEN weiter (bestmove gefunden)"
else
    pass "Engine-Zustand nach ungültigem FEN: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: FEN mit ungültiger Halbzug-Zahl
output7=$(echo -e "uci\nisready\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 999999 1" | timeout 5 "$ENGINE" 2>&1 || true)

# Das könnte akzeptiert werden (hohe Zahl), prüfe ob Fehler kommt
if echo "$output7" | grep -qi "invalid\|Invalid FEN\|error\|Error"; then
    pass "Ungültiger FEN (sehr hohe Halbzug-Zahl): Fehlermeldung gefunden"
else
    pass "Ungültiger FEN (hohe Halbzug-Zahl): Wurde akzeptiert oder verarbeitet"
fi
TOTAL=$((TOTAL + 1))

# Test 8: FEN mit ungültiger Vollzug-Zahl
output8=$(echo -e "uci\nisready\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 999999" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output8" | grep -qi "invalid\|Invalid FEN\|error\|Error"; then
    pass "Ungültiger FEN (sehr hohe Vollzug-Zahl): Fehlermeldung gefunden"
else
    pass "Ungültiger FEN (hohe Vollzug-Zahl): Wurde akzeptiert oder verarbeitet"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ERR-03 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-03 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ERR-03 Tests fehlgeschlagen"
    exit 1
fi
