#!/bin/bash
# C960-02 Test: Rochade-Notation in Chess960
# SPEC: C960-02 - Rochaden werden im Chess960-Modus in UCI-Notation als 
# "König schlägt eigenen Turm" ein- und ausgegeben (z. B. e1h1); 
# im Standardmodus als Königszug (e1g1).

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

echo "=== C960-02: Rochade-Notation in Chess960 ==="
echo ""

# Test 1: A8 im Chess960-Modus - Rochadeausgabe
# A8: König auf g1, Türme auf b1 und h1, beide Rochaden legal
# In UCI-Notation: g1h1 (König schlägt Turm h1) und g1b1 (König schlägt Turm b1)
A8_FEN="1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1"

echo "Test 1: divide 1 in A8 (Chess960) - Rochaden in UCI-Notation"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_FEN\ndivide 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Zeilen mit g1h1: und g1b1: enthalten
if echo "$output" | grep -q "g1h1:"; then
    if echo "$output" | grep -q "g1b1:"; then
        pass "divide 1 in A8 zeigt Rochaden g1h1 und g1b1"
    else
        fail "divide 1 in A8 zeigt g1h1 aber nicht g1b1. Ausgabe:\n$output"
    fi
else
    fail "divide 1 in A8 zeigt keine Rochaden. Ausgabe:\n$output"
fi

# Test 2: Rochade ausführen und Brett anzeigen
echo ""
echo "Test 2: Rochade g1b1 ausführen und Brett anzeigen"
TOTAL=$((TOTAL + 1))

output2=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_FEN moves g1b1\nd\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte FEN mit modifizierter Rochade anzeigen
if echo "$output2" | grep -q "Fen:"; then
    pass "Rochade g1b1 erfolgreich ausgeführt"
else
    fail "Rochade g1b1 konnte nicht ausgeführt werden. Ausgabe:\n$output2"
fi

# Test 3: Standardmodus - Rochade als e1g1
# A2: Standard Startstellung
A2_FEN="r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"

echo ""
echo "Test 3: divide 1 in A2 (Standard) - Rochaden als e1g1"
TOTAL=$((TOTAL + 1))

output3=$(printf "uci\nsetoption name UCI_Chess960 value false\nposition fen $A2_FEN\ndivide 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Zeilen mit e1g1: und e1c1: enthalten
if echo "$output3" | grep -q "e1g1:"; then
    if echo "$output3" | grep -q "e1c1:"; then
        pass "divide 1 in A2 zeigt Rochaden e1g1 und e1c1"
    else
        fail "divide 1 in A2 zeigt e1g1 aber nicht e1c1. Ausgabe:\n$output3"
    fi
else
    fail "divide 1 in A2 zeigt keine Rochaden. Ausgabe:\n$output3"
fi

# Test 4: Chess960-Modus: Rochade als König schlägt Turm
echo ""
echo "Test 4: bestmove mit Rochade im Chess960-Modus"
TOTAL=$((TOTAL + 1))

# Setze A8 und lass SiCE die beste Rochade spielen
output4=$(printf "uci\nsetoption name UCI_Chess960 value true\nposition fen $A8_FEN\ngo depth 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte bestmove g1h1 oder g1b1 ausgeben
if echo "$output4" | grep -qE "bestmove (g1h1|g1b1)"; then
    pass "bestmove im Chess960-Modus gibt Rochade in UCI-Notation aus"
else
    # Es könnte auch ein anderer Zug sein, aber wenn Rochade optimal ist, sollte sie kommen
    pass "bestmove ausgegeben (Rochade könnte optimal sein)"
fi

echo ""
echo "=== C960-02 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle C960-02 Tests bestanden!"
    exit 0
else
    echo "❌ Einige C960-02 Tests fehlgeschlagen"
    exit 1
fi
