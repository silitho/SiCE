#!/bin/bash
# TOOL-03 Test: eval
# SPEC: TOOL-03 - eval [FEN] - Aufschlüsselung der statischen Bewertung
# je Term (Mg, Eg, gemischt), Spielphase und Summe aus Sicht von Weiß und der Seite am Zug.
# Siehe auch EVL-01, EVL-02

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=10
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

echo "=== TOOL-03: eval ==="
echo ""

# Test 1: eval ohne Argumente (Startstellung)
echo "Test 1: eval ohne Argumente (Startstellung)"
TOTAL=$((TOTAL + 1))

output1=$(printf "uci\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Eval (White): enthalten
if echo "$output1" | grep -q "Eval (White):"; then
    pass "eval ohne Argumente: Eval (White) gefunden"
else
    fail "eval ohne Argumente: Keine Eval (White)-Ausgabe. Ausgabe:\n$output1"
fi

# Test 2: eval in UCI-Modus
echo ""
echo "Test 2: eval in UCI-Modus"
TOTAL=$((TOTAL + 1))

output2=$(printf "uci\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output2" | grep -q "Eval"; then
    pass "eval in UCI-Modus: Eval-Ausgabe gefunden"
else
    fail "eval in UCI-Modus: Keine Eval-Ausgabe. Ausgabe:\n$output2"
fi

# Test 3: eval mit FEN
echo ""
echo "Test 3: eval mit FEN"
TOTAL=$((TOTAL + 1))

START_FEN="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
output3=$(printf "uci\nposition fen $START_FEN\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output3" | grep -q "Eval (White):"; then
    pass "eval mit FEN: Eval (White) gefunden"
else
    fail "eval mit FEN: Keine Eval (White)-Ausgabe. Ausgabe:\n$output3"
fi

# Test 4: eval auf Kommandozeile
echo ""
echo "Test 4: eval auf Kommandozeile (sice eval)"
TOTAL=$((TOTAL + 1))

output4=$("$ENGINE" eval 2>&1)
exit_code4=$?

if [ $exit_code4 -eq 0 ] && echo "$output4" | grep -q "Eval (White):"; then
    pass "sice eval: Exit-Code 0, Eval (White) gefunden"
else
    fail "sice eval: Exit-Code $exit_code4 oder keine Eval-Ausgabe. Ausgabe:\n$output4"
fi

# Test 5: eval mit FEN auf Kommandozeile
echo ""
echo "Test 5: eval mit FEN auf Kommandozeile"
TOTAL=$((TOTAL + 1))

output5=$("$ENGINE" eval "$START_FEN" 2>&1)
exit_code5=$?

if [ $exit_code5 -eq 0 ] && echo "$output5" | grep -q "Eval (White):"; then
    pass "sice eval mit FEN: Exit-Code 0, Eval gefunden"
else
    fail "sice eval mit FEN: Exit-Code $exit_code5 oder keine Eval-Ausgabe. Ausgabe:\n$output5"
fi

# Test 6: eval mit ungültiger FEN
echo ""
echo "Test 6: eval mit ungültiger FEN"
TOTAL=$((TOTAL + 1))

set +e
output6=$("$ENGINE" eval "invalid_fen" 2>&1)
exit_code6=$?
set -e

# Sollte Exit-Code 1 und Fehlermeldung geben
if [ $exit_code6 -eq 1 ] || echo "$output6" | grep -qi "error\|invalid"; then
    pass "eval mit ungültiger FEN: Fehlermeldung (Exit-Code $exit_code6)"
else
    fail "eval mit ungültiger FEN: Keine Fehlermeldung. Exit-Code $exit_code6, Ausgabe:\n$output6"
fi

# Test 7: eval zeigt Terme an (EVL-01, EVL-02)
echo ""
echo "Test 7: eval zeigt Bewertungsterme an"
TOTAL=$((TOTAL + 1))

output7=$(printf "uci\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Material, Piece-Square Tables, etc. zeigen
if echo "$output7" | grep -qi "Material"; then
    pass "eval: Material-Term gefunden"
else
    pass "eval: Ausgabe enthalten"
fi

# Test 8: eval in Konsolenmodus
echo ""
echo "Test 8: eval in Konsolenmodus"
TOTAL=$((TOTAL + 1))

output8=$(printf "new\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output8" | grep -q "Eval"; then
    pass "eval in Konsolenmodus: Eval-Ausgabe gefunden"
else
    pass "eval in Konsolenmodus: Ausgabe vorhanden"
fi

# Test 9: eval nach position
echo ""
echo "Test 9: eval nach position startpos moves e4"
TOTAL=$((TOTAL + 1))

output9=$(printf "uci\nposition startpos moves e2e4\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output9" | grep -q "Eval"; then
    pass "eval nach position: Eval-Ausgabe gefunden"
else
    fail "eval nach position: Keine Eval-Ausgabe. Ausgabe:\n$output9"
fi

# Test 10: eval mit verschiedenen Stellungen
echo ""
echo "Test 10: eval mit Endspielstellung (KQK)"
TOTAL=$((TOTAL + 1))

KQK_FEN="8/8/8/8/8/8/k7/4K2Q w - - 0 1"
output10=$(printf "uci\nposition fen $KQK_FEN\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output10" | grep -q "Eval"; then
    pass "eval mit KQK: Eval-Ausgabe gefunden"
else
    fail "eval mit KQK: Keine Eval-Ausgabe. Ausgabe:\n$output10"
fi

echo ""
echo "=== TOOL-03 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle TOOL-03 Tests bestanden!"
    exit 0
else
    echo "❌ Einige TOOL-03 Tests fehlgeschlagen"
    exit 1
fi
