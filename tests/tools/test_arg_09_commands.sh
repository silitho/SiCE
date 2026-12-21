#!/bin/bash
# ARG-09 Test: sice bench/perft/eval/divide auf der Kommandozeile
# SPEC: ARG-09 - Befehle: bench [Tiefe], perft <Tiefe> [FEN], divide <Tiefe> [FEN],
# eval [FEN]. Nach dem Befehl beendet sich SiCE.
# Exit-Code: 0 Erfolg, 1 Befehl fehlgeschlagen (z. B. ungültige FEN), 2 ungültiger Aufruf.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=30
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

# Funktion zum Extrahieren der Nodes
extract_nodes() {
    local output="$1"
    echo "$output" | grep -oE 'Nodes: [0-9]+' | grep -oE '[0-9]+' | head -1 || echo "0"
}

echo "=== ARG-09: sice Befehle (bench, perft, divide, eval) ==="
echo ""

# Test 1: sice bench
echo "Test 1: sice bench"
TOTAL=$((TOTAL + 1))

output1=$("$ENGINE" bench 2>&1)
exit_code1=$?

if [ $exit_code1 -eq 0 ] && echo "$output1" | grep -q "Nodes:"; then
    pass "sice bench: Exit-Code 0, Nodes gefunden"
else
    fail "sice bench: Exit-Code $exit_code1 oder keine Nodes. Ausgabe:\n$output1"
fi

# Test 2: sice bench 5
echo ""
echo "Test 2: sice bench 5"
TOTAL=$((TOTAL + 1))

output2=$("$ENGINE" bench 5 2>&1)
exit_code2=$?

if [ $exit_code2 -eq 0 ] && echo "$output2" | grep -q "Nodes:"; then
    pass "sice bench 5: Exit-Code 0, Nodes gefunden"
else
    fail "sice bench 5: Exit-Code $exit_code2 oder keine Nodes. Ausgabe:\n$output2"
fi

# Test 3: sice perft 1
echo ""
echo "Test 3: sice perft 1"
TOTAL=$((TOTAL + 1))

output3=$("$ENGINE" perft 1 2>&1)
exit_code3=$?
nodes3=$(extract_nodes "$output3")

if [ $exit_code3 -eq 0 ] && [ "$nodes3" = "20" ]; then
    pass "sice perft 1: Exit-Code 0, Nodes=$nodes3 (erwartet 20)"
else
    fail "sice perft 1: Exit-Code $exit_code3 oder Nodes=$nodes3 (erwartet 20). Ausgabe:\n$output3"
fi

# Test 4: sice perft 2
echo ""
echo "Test 4: sice perft 2"
TOTAL=$((TOTAL + 1))

output4=$("$ENGINE" perft 2 2>&1)
exit_code4=$?
nodes4=$(extract_nodes "$output4")

if [ $exit_code4 -eq 0 ] && [ "$nodes4" = "400" ]; then
    pass "sice perft 2: Exit-Code 0, Nodes=$nodes4 (erwartet 400)"
else
    fail "sice perft 2: Exit-Code $exit_code4 oder Nodes=$nodes4 (erwartet 400). Ausgabe:\n$output4"
fi

# Test 5: sice perft 3
echo ""
echo "Test 5: sice perft 3"
TOTAL=$((TOTAL + 1))

output5=$("$ENGINE" perft 3 2>&1)
exit_code5=$?
nodes5=$(extract_nodes "$output5")

if [ $exit_code5 -eq 0 ] && [ "$nodes5" = "8902" ]; then
    pass "sice perft 3: Exit-Code 0, Nodes=$nodes5 (erwartet 8902)"
else
    fail "sice perft 3: Exit-Code $exit_code5 oder Nodes=$nodes5 (erwartet 8902). Ausgabe:\n$output5"
fi

# Test 6: sice perft mit FEN
echo ""
echo "Test 6: sice perft mit FEN"
TOTAL=$((TOTAL + 1))

START_FEN="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
output6=$("$ENGINE" perft 1 "$START_FEN" 2>&1)
exit_code6=$?
nodes6=$(extract_nodes "$output6")

if [ $exit_code6 -eq 0 ] && [ "$nodes6" = "20" ]; then
    pass "sice perft mit FEN: Exit-Code 0, Nodes=$nodes6"
else
    fail "sice perft mit FEN: Exit-Code $exit_code6 oder Nodes=$nodes6. Ausgabe:\n$output6"
fi

# Test 7: sice divide 1
echo ""
echo "Test 7: sice divide 1"
TOTAL=$((TOTAL + 1))

output7=$("$ENGINE" divide 1 2>&1)
exit_code7=$?

if [ $exit_code7 -eq 0 ] && echo "$output7" | grep -q "Nodes:"; then
    pass "sice divide 1: Exit-Code 0, Nodes gefunden"
else
    fail "sice divide 1: Exit-Code $exit_code7 oder keine Nodes. Ausgabe:\n$output7"
fi

# Test 8: sice divide mit FEN
echo ""
echo "Test 8: sice divide mit FEN"
TOTAL=$((TOTAL + 1))

output8=$("$ENGINE" divide 1 "$START_FEN" 2>&1)
exit_code8=$?

if [ $exit_code8 -eq 0 ] && echo "$output8" | grep -q "Nodes:"; then
    pass "sice divide mit FEN: Exit-Code 0, Nodes gefunden"
else
    fail "sice divide mit FEN: Exit-Code $exit_code8 oder keine Nodes. Ausgabe:\n$output8"
fi

# Test 9: sice eval
echo ""
echo "Test 9: sice eval"
TOTAL=$((TOTAL + 1))

output9=$("$ENGINE" eval 2>&1)
exit_code9=$?

if [ $exit_code9 -eq 0 ] && echo "$output9" | grep -q "Eval (White):"; then
    pass "sice eval: Exit-Code 0, Eval (White) gefunden"
else
    fail "sice eval: Exit-Code $exit_code9 oder keine Eval-Ausgabe. Ausgabe:\n$output9"
fi

# Test 10: sice eval mit FEN
echo ""
echo "Test 10: sice eval mit FEN"
TOTAL=$((TOTAL + 1))

output10=$("$ENGINE" eval "$START_FEN" 2>&1)
exit_code10=$?

if [ $exit_code10 -eq 0 ] && echo "$output10" | grep -q "Eval"; then
    pass "sice eval mit FEN: Exit-Code 0, Eval gefunden"
else
    fail "sice eval mit FEN: Exit-Code $exit_code10 oder keine Eval-Ausgabe. Ausgabe:\n$output10"
fi

# Test 11: sice perft mit ungültiger FEN
echo ""
echo "Test 11: sice perft mit ungültiger FEN"
TOTAL=$((TOTAL + 1))

set +e
output11=$("$ENGINE" perft 1 "invalid_fen" 2>&1)
exit_code11=$?
set -e

# Sollte Exit-Code 1 geben
if [ $exit_code11 -eq 1 ] || echo "$output11" | grep -qi "error\|invalid"; then
    pass "sice perft mit ungültiger FEN: Exit-Code $exit_code11 (Fehler)"
else
    fail "sice perft mit ungültiger FEN: Exit-Code $exit_code11 (erwartet 1). Ausgabe:\n$output11"
fi

# Test 12: sice eval mit ungültiger FEN
echo ""
echo "Test 12: sice eval mit ungültiger FEN"
TOTAL=$((TOTAL + 1))

set +e
output12=$("$ENGINE" eval "invalid_fen" 2>&1)
exit_code12=$?
set -e

# Sollte Exit-Code 1 geben
if [ $exit_code12 -eq 1 ] || echo "$output12" | grep -qi "error\|invalid"; then
    pass "sice eval mit ungültiger FEN: Exit-Code $exit_code12 (Fehler)"
else
    fail "sice eval mit ungültiger FEN: Exit-Code $exit_code12 (erwartet 1). Ausgabe:\n$output12"
fi

echo ""
echo "=== ARG-09 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-09 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-09 Tests fehlgeschlagen"
    exit 1
fi
