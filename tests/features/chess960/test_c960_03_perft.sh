#!/bin/bash
# C960-03 Test: Perft im Chess960-Modus
# SPEC: C960-03 - Perft im Chess960-Modus MUSS exakt stimmen.
# Anhang A, A7 und A8: d1 bis d4 stimmen exakt.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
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

# Funktion zum Extrahieren der Nodes aus Perft-Ausgabe
extract_nodes() {
    local output="$1"
    echo "$output" | grep -oE 'Nodes: [0-9]+' | grep -oE '[0-9]+' | head -1 || echo "0"
}

# Erwartete Werte aus SPEC Anhang A:
# A7: bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9
# d1=21, d2=528, d3=12189, d4=326672, d5=8146062

# A8: 1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1
# d1=24, d2=479, d3=10954, d4=237166, d5=5499831

echo "=== C960-03: Perft im Chess960-Modus ==="
echo ""

A7_XFEN="bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9"

# Test 1: A7 Perft Tiefe 1
echo "Test 1: A7 Perft Tiefe 1 (erwartet: 21)"
TOTAL=$((TOTAL + 1))

output1=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A7_XFEN\nperft 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes1=$(extract_nodes "$output1")

if [ "$nodes1" = "21" ]; then
    pass "A7 Perft 1: $nodes1 Knoten (erwartet 21)"
else
    fail "A7 Perft 1: $nodes1 Knoten (erwartet 21). Ausgabe:\n$output1"
fi

# Test 2: A7 Perft Tiefe 2
echo ""
echo "Test 2: A7 Perft Tiefe 2 (erwartet: 528)"
TOTAL=$((TOTAL + 1))

output2=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A7_XFEN\nperft 2\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes2=$(extract_nodes "$output2")

if [ "$nodes2" = "528" ]; then
    pass "A7 Perft 2: $nodes2 Knoten (erwartet 528)"
else
    fail "A7 Perft 2: $nodes2 Knoten (erwartet 528). Ausgabe:\n$output2"
fi

# Test 3: A7 Perft Tiefe 3
echo ""
echo "Test 3: A7 Perft Tiefe 3 (erwartet: 12189)"
TOTAL=$((TOTAL + 1))

output3=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A7_XFEN\nperft 3\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes3=$(extract_nodes "$output3")

if [ "$nodes3" = "12189" ]; then
    pass "A7 Perft 3: $nodes3 Knoten (erwartet 12189)"
else
    fail "A7 Perft 3: $nodes3 Knoten (erwartet 12189). Ausgabe:\n$output3"
fi

# Test 4: A7 Perft Tiefe 4
echo ""
echo "Test 4: A7 Perft Tiefe 4 (erwartet: 326672)"
TOTAL=$((TOTAL + 1))

output4=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A7_XFEN\nperft 4\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes4=$(extract_nodes "$output4")

if [ "$nodes4" = "326672" ]; then
    pass "A7 Perft 4: $nodes4 Knoten (erwartet 326672)"
else
    fail "A7 Perft 4: $nodes4 Knoten (erwartet 326672). Ausgabe:\n$output4"
fi

A8_XFEN="1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1"

# Test 5: A8 Perft Tiefe 1
echo ""
echo "Test 5: A8 Perft Tiefe 1 (erwartet: 24)"
TOTAL=$((TOTAL + 1))

output5=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_XFEN\nperft 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes5=$(extract_nodes "$output5")

if [ "$nodes5" = "24" ]; then
    pass "A8 Perft 1: $nodes5 Knoten (erwartet 24)"
else
    fail "A8 Perft 1: $nodes5 Knoten (erwartet 24). Ausgabe:\n$output5"
fi

# Test 6: A8 Perft Tiefe 2
echo ""
echo "Test 6: A8 Perft Tiefe 2 (erwartet: 479)"
TOTAL=$((TOTAL + 1))

output6=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_XFEN\nperft 2\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes6=$(extract_nodes "$output6")

if [ "$nodes6" = "479" ]; then
    pass "A8 Perft 2: $nodes6 Knoten (erwartet 479)"
else
    fail "A8 Perft 2: $nodes6 Knoten (erwartet 479). Ausgabe:\n$output6"
fi

# Test 7: A8 Perft Tiefe 3
echo ""
echo "Test 7: A8 Perft Tiefe 3 (erwartet: 10954)"
TOTAL=$((TOTAL + 1))

output7=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_XFEN\nperft 3\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes7=$(extract_nodes "$output7")

if [ "$nodes7" = "10954" ]; then
    pass "A8 Perft 3: $nodes7 Knoten (erwartet 10954)"
else
    fail "A8 Perft 3: $nodes7 Knoten (erwartet 10954). Ausgabe:\n$output7"
fi

# Test 8: A8 Perft Tiefe 4
echo ""
echo "Test 8: A8 Perft Tiefe 4 (erwartet: 237166)"
TOTAL=$((TOTAL + 1))

output8=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_XFEN\nperft 4\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes8=$(extract_nodes "$output8")

if [ "$nodes8" = "237166" ]; then
    pass "A8 Perft 4: $nodes8 Knoten (erwartet 237166)"
else
    fail "A8 Perft 4: $nodes8 Knoten (erwartet 237166). Ausgabe:\n$output8"
fi

echo ""
echo "=== C960-03 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle C960-03 Tests bestanden!"
    exit 0
else
    echo "❌ Einige C960-03 Tests fehlgeschlagen"
    exit 1
fi
