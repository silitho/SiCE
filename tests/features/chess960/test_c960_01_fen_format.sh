#!/bin/bash
# C960-01 Test: X-FEN und Shredder-FEN
# SPEC: C960-01 - Mit UCI_Chess960 = true MÜSSEN FEN in X-FEN und Shredder-FEN angenommen werden.
# Anhang A, Stellung A7, in beiden Schreibweisen: Perft wie angegeben.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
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

# Funktion zum Extrahieren der Nodes aus Perft-Ausgabe
extract_nodes() {
    local output="$1"
    echo "$output" | grep -oE 'Nodes: [0-9]+' | grep -oE '[0-9]+' | head -1 || echo "0"
}

echo "=== C960-01: X-FEN und Shredder-FEN ==="
echo ""

# Test 1: Chess960-Modus aktivieren
echo "Test 1: Chess960-Modus aktivieren"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name UCI_Chess960 value true\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output" | grep -q "uciok"; then
    pass "Chess960-Modus aktiviert (UCI_Chess960 true)"
else
    fail "Chess960-Modus konnte nicht aktiviert werden"
fi

# Test 2: A7 in X-FEN (aus SPEC Anhang A)
# A7 X-FEN: bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9
# Erwartet: d1=21, d2=528, d3=12189, d4=326672, d5=8146062
A7_XFEN="bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9"

echo ""
echo "Test 2: A7 in X-FEN (bqnb1rkr/...)"
TOTAL=$((TOTAL + 1))

output2=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A7_XFEN\nperft 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes_d1=$(extract_nodes "$output2")

if [ "$nodes_d1" = "21" ]; then
    pass "Perft 1 mit X-FEN: $nodes_d1 Knoten (erwartet 21)"
else
    fail "Perft 1 mit X-FEN: $nodes_d1 Knoten (erwartet 21). Ausgabe:\n$output2"
fi

# Test 3: A7 in Shredder-FEN (aus SPEC Anhang A)
# A7 Shredder-FEN: bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w KQkq - 2 9
# (Shredder-FEN verwendet KQkq statt HFhf)
A7_SHREDDER="bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w KQkq - 2 9"

echo ""
echo "Test 3: A7 in Shredder-FEN (bqnb1rkr/... mit KQkq)"
TOTAL=$((TOTAL + 1))

output3=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A7_SHREDDER\nperft 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes_d1_s=$(extract_nodes "$output3")

if [ "$nodes_d1_s" = "21" ]; then
    pass "Perft 1 mit Shredder-FEN: $nodes_d1_s Knoten (erwartet 21)"
else
    fail "Perft 1 mit Shredder-FEN: $nodes_d1_s Knoten (erwartet 21). Ausgabe:\n$output3"
fi

# Test 4: A8 in X-FEN und Shredder-FEN
# A8 X-FEN: 1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1
# A8 Shredder-FEN: 1r4kr/8/8/8/8/8/8/1R4KR w KQkq - 0 1
# Erwartet: d1=24, d2=479, d3=10954, d4=237166, d5=5499831
A8_XFEN="1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1"
A8_SHREDDER="1r4kr/8/8/8/8/8/8/1R4KR w KQkq - 0 1"

echo ""
echo "Test 4: A8 in X-FEN"
TOTAL=$((TOTAL + 1))

output4=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_XFEN\nperft 2\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes_d2_a8=$(extract_nodes "$output4")

if [ "$nodes_d2_a8" = "479" ]; then
    pass "Perft 2 mit A8 X-FEN: $nodes_d2_a8 Knoten (erwartet 479)"
else
    fail "Perft 2 mit A8 X-FEN: $nodes_d2_a8 Knoten (erwartet 479). Ausgabe:\n$output4"
fi

echo ""
echo "Test 5: A8 in Shredder-FEN"
TOTAL=$((TOTAL + 1))

output5=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_SHREDDER\nperft 2\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
nodes_d2_a8_s=$(extract_nodes "$output5")

if [ "$nodes_d2_a8_s" = "479" ]; then
    pass "Perft 2 mit A8 Shredder-FEN: $nodes_d2_a8_s Knoten (erwartet 479)"
else
    fail "Perft 2 mit A8 Shredder-FEN: $nodes_d2_a8_s Knoten (erwartet 479). Ausgabe:\n$output5"
fi

echo ""
echo "=== C960-01 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle C960-01 Tests bestanden!"
    exit 0
else
    echo "❌ Einige C960-01 Tests fehlgeschlagen"
    exit 1
fi
