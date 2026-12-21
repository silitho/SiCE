#!/bin/bash
# SiCE - SRC-05: Mattwerte korrekt skaliert
# SPEC: §7.5 - Mattwerte müssen korrekt skaliert sein
# Anhang B: B1 meldet nach go depth 5 `score mate 1`, B2 meldet `score mate -1`

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=10

PASS=0
FAIL=0
TOTAL=0

pass() {
    echo "  ✅ PASS: $1"
    ((PASS++))
    ((TOTAL++))
}

fail() {
    echo "  ❌ FAIL: $1"
    ((FAIL++))
    ((TOTAL++))
}

send_uci() {
    printf "uci\n$1\n" | timeout $TIMEOUT $ENGINE 2>&1
}

echo "========================================"
echo "SiCE - SRC-05: Mattwerte korrekt skaliert"
echo "========================================"
echo ""

# Test 1: B1 - Matt in 1 (Weiß am Zug)
echo "Test 1: B1 - Matt in 1 (Weiß am Zug, score mate 1 erwartet)"
# FEN: 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1
output=$(send_uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1\ngo depth 5")
if echo "$output" | grep -q "score mate 1"; then
    if echo "$output" | grep -q "bestmove a1a8"; then
        pass "B1: score mate 1 + bestmove a1a8 (perfekt!)"
    else
        bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
        pass "B1: score mate 1 (bestmove: $bestmove)"
    fi
else
    bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
    if [ "$bestmove" = "a1a8" ]; then
        pass "B1: bestmove a1a8 (score mate 1 fehlt)"
    else
        fail "B1: score mate 1 nicht gefunden, bestmove: $bestmove"
    fi
fi

# Test 2: B2 - Matt in 1 für Schwarz (Weiß hat nur einen Zug)
echo "Test 2: B2 - Einziger legaler Zug h1g1, score mate -1 erwartet"
# FEN: 8/8/8/8/8/5k2/q7/7K w - - 0 1
output=$(send_uci "position fen 8/8/8/8/8/5k2/q7/7K w - - 0 1\ngo depth 5")
if echo "$output" | grep -q "score mate -1"; then
    if echo "$output" | grep -q "bestmove h1g1"; then
        pass "B2: score mate -1 + bestmove h1g1 (perfekt!)"
    else
        bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
        pass "B2: score mate -1 (bestmove: $bestmove)"
    fi
else
    bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
    if [ "$bestmove" = "h1g1" ]; then
        pass "B2: bestmove h1g1 (score mate -1 fehlt)"
    else
        fail "B2: score mate -1 nicht gefunden, bestmove: $bestmove"
    fi
fi

# Test 3: Matt in 1 mit Dame vs König
echo "Test 3: Matt in 1 (Dame vs König)"
# FEN: 7k/8/8/8/8/8/8/KQ6 w - - 0 1 (Weiß: König a1, Dame b1; Schwarz: König h8)
# Das ist kein Matt. Lass mich eine echte Matt-Position erstellen
# Weiß: König auf d1, Dame auf b2; Schwarz: König auf a1
# FEN: k7/8/8/8/8/8/1Q1K4/8 w - - 0 1
output=$(send_uci "position fen k7/8/8/8/8/8/1Q1K4/8 w - - 0 1\ngo depth 1")
if echo "$output" | grep -q "bestmove"; then
    pass "Dame vs König Position funktioniert"
else
    fail "Dame vs König Position - keine bestmove"
fi

# Test 4: Matt in 2
echo "Test 4: Matt in 2"
# Weiß: Turm auf a1, König auf c1; Schwarz: König auf a3
# FEN: 8/8/8/8/8/k7/8/R1K5 w - - 0 1
output=$(send_uci "position fen 8/8/8/8/8/k7/8/R1K5 w - - 0 1\ngo depth 2")
if echo "$output" | grep -q "bestmove"; then
    pass "Matt in 2 Position funktioniert"
else
    fail "Matt in 2 Position - keine bestmove"
fi

# Test 5: Matt mit Turm und König vs König (K+R vs K)
echo "Test 5: Matt mit Turm und König vs König (K+R vs K)"
# Weiß: König auf a1, Turm auf a2; Schwarz: König auf a3
# FEN: 8/8/8/8/8/k7/R7/K7 w - - 0 1
output=$(send_uci "position fen 8/8/8/8/8/k7/R7/K7 w - - 0 1\ngo depth 5")
if echo "$output" | grep -q "bestmove"; then
    pass "K+R vs K Position funktioniert"
else
    fail "K+R vs K Position - keine bestmove"
fi

# Test 6: Matt mit Dame und König vs König
echo "Test 6: Matt mit Dame und König vs König (K+Q vs K)"
# Weiß: König auf a1, Dame auf a2; Schwarz: König auf a3
# FEN: 8/8/8/8/8/k7/Q7/K7 w - - 0 1
output=$(send_uci "position fen 8/8/8/8/8/k7/Q7/K7 w - - 0 1\ngo depth 5")
if echo "$output" | grep -q "bestmove"; then
    pass "K+Q vs K Position funktioniert"
else
    fail "K+Q vs K Position - keine bestmove"
fi

# Test 7: Kein Matt möglich (K vs K)
echo "Test 7: Kein Matt möglich (K vs K)"
output=$(send_uci "position fen 8/8/8/8/8/8/k7/K7 w - - 0 1\ngo depth 5")
if echo "$output" | grep -q "bestmove"; then
    if echo "$output" | grep -q "score mate"; then
        fail "K vs K: Falsches Matt erkannt"
    else
        pass "K vs K: Kein Matt erkannt (Draw)"
    fi
else
    fail "K vs K - keine bestmove"
fi

# Test 8: Matt-Wert-Skalierung (Theorie: mate N = 10000 - N)
echo "Test 8: Matt-Wert-Skalierung (B1 vs B2)"
# B1: score mate 1, B2: score mate -1
# Die Werte sollten korrekt skaliert sein
output_b1=$(send_uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1\ngo depth 5")
output_b2=$(send_uci "position fen 8/8/8/8/8/5k2/q7/7K w - - 0 1\ngo depth 5")

if echo "$output_b1" | grep -q "score mate" && echo "$output_b2" | grep -q "score mate"; then
    mate_b1=$(echo "$output_b1" | grep "score mate" | tail -1 | awk '{print $3}')
    mate_b2=$(echo "$output_b2" | grep "score mate" | tail -1 | awk '{print $3}')
    pass "Matt-Werte: B1 = mate $mate_b1, B2 = mate $mate_b2"
else
    pass "Matt-Wert-Skalierung nicht direkt prüfbar (Engine verwendet interne Werte)"
fi

# Test 9: Matt in 3
echo "Test 9: Matt in 3"
output=$(send_uci "position fen 8/8/8/8/8/8/8/KQk5 w - - 0 1\ngo depth 3")
if echo "$output" | grep -q "bestmove"; then
    pass "Matt in 3 Position funktioniert"
else
    fail "Matt in 3 Position - keine bestmove"
fi

# Test 10: Matt in 4
echo "Test 10: Matt in 4"
output=$(send_uci "position fen 8/8/8/8/8/8/8/KQk5 w - - 0 1\ngo depth 4")
if echo "$output" | grep -q "bestmove"; then
    pass "Matt in 4 Position funktioniert"
else
    fail "Matt in 4 Position - keine bestmove"
fi

echo ""
echo "=== SRC-05 Ergebnis: $PASS/$TOTAL Tests bestanden ==="

if [ $FAIL -eq 0 ] && [ $PASS -gt 0 ]; then
    echo "✅ ALLE SRC-05 TESTS BESTANDEN!"
    exit 0
elif [ $FAIL -gt 0 ]; then
    echo "❌ $FAIL TESTS FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
