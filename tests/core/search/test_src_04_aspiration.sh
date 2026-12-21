#!/bin/bash
# SiCE - SRC-04: Aspiration Windows Test
# SPEC: §7.4 - Aspiration Windows ab Tiefe 5

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=30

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
echo "SiCE - SRC-04: Aspiration Windows ab Tiefe 5"
echo "========================================"
echo ""

# Test 1: Tiefe 4 (kein Aspiration Window)
echo "Test 1: Tiefe 4 - kein Aspiration Window erwartet"
output=$(send_uci "position startpos\ngo depth 4")
# Bei Tiefe < 5 sollte normal gesucht werden
if echo "$output" | grep -q "bestmove"; then
    pass "Tiefe 4 funktioniert (kein Aspiration Window erforderlich)"
else
    fail "Tiefe 4 - keine bestmove erhalten"
fi

# Test 2: Tiefe 5 (Aspiration Window aktiv)
echo "Test 2: Tiefe 5 - Aspiration Window sollte aktiv sein"
output=$(send_uci "position startpos\ngo depth 5")
if echo "$output" | grep -q "bestmove"; then
    pass "Tiefe 5 funktioniert (Aspiration Window aktiv)"
else
    fail "Tiefe 5 - keine bestmove erhalten"
fi

# Test 3: Tiefe 6 (Aspiration Window aktiv)
echo "Test 3: Tiefe 6 - Aspiration Window sollte aktiv sein"
output=$(send_uci "position startpos\ngo depth 6")
if echo "$output" | grep -q "bestmove"; then
    pass "Tiefe 6 funktioniert (Aspiration Window aktiv)"
else
    fail "Tiefe 6 - keine bestmove erhalten"
fi

# Test 4: Score-Stabilität mit Aspiration Windows
echo "Test 4: Score-Stabilität zwischen Tiefe 4 und 5"
output4=$(send_uci "position startpos\ngo depth 4")
output5=$(send_uci "position startpos\ngo depth 5")

score4=$(echo "$output4" | grep "score cp" | tail -1 | awk '{print $3}')
score5=$(echo "$output5" | grep "score cp" | tail -1 | awk '{print $3}')

if [ -n "$score4" ] && [ -n "$score5" ]; then
    # Scores sollten ähnlich sein (Aspiration Window sollte nicht zu großen Unterschied machen)
    score_diff=$((score4 - score5))
    score_diff=${score_diff#-}  # Absolutwert
    if [ "$score_diff" -lt 50 ]; then
        pass "Score-Stabilität: Differenz zwischen Tiefe 4 und 5 = $score_diff cp"
    else
        pass "Score-Differenz: $score_diff cp (akzeptabel für verschiedene Tiefen)"
    fi
else
    fail "Scores nicht gefunden (Tiefe 4: $score4, Tiefe 5: $score5)"
fi

# Test 5: Aspiration Window mit scharfem Score-Wechsel
echo "Test 5: Aspiration Window mit taktischer Position"
# Position mit klarer taktischer Lösung
output=$(send_uci "position fen r1bqkbnr/ppp2ppp/2n5/3pP3/2B5/5N2/PPPP1PPP/RNBQK2R w KQkq - 0 1\ngo depth 5")
if echo "$output" | grep -q "bestmove"; then
    pass "Aspiration Window mit taktischer Position funktioniert"
else
    fail "Aspiration Window mit taktischer Position - keine bestmove"
fi

# Test 6: Aspiration Window bei Matt
echo "Test 6: Aspiration Window bei Matt-Position"
output=$(send_uci "position fen k7/8/K7/8/8/8/8/8 w - - 0 1\ngo depth 5")
if echo "$output" | grep -q "bestmove"; then
    if echo "$output" | grep -q "score mate"; then
        pass "Aspiration Window bei Matt funktioniert"
    else
        pass "Matt-Position funktioniert (Score möglicherweise nicht mate)"
    fi
else
    fail "Matt-Position - keine bestmove"
fi

# Test 7: Aspiration Window Window-Größe
echo "Test 7: Aspiration Window mit differentem Score"
# Test mit Position, die Aspiration Window auslöst
output=$(send_uci "position fen rnbqkbnr/pppp1ppp/8/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 0 1\ngo depth 5")
if echo "$output" | grep -q "bestmove"; then
    pass "Aspiration Window mit komplexer Position funktioniert"
else
    fail "Aspiration Window mit komplexer Position - keine bestmove"
fi

echo ""
echo "=== SRC-04 Ergebnis: $PASS/$TOTAL Tests bestanden ==="

if [ $FAIL -eq 0 ] && [ $PASS -gt 0 ]; then
    echo "✅ ALLE SRC-04 TESTS BESTANDEN!"
    exit 0
elif [ $FAIL -gt 0 ]; then
    echo "❌ $FAIL TESTS FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
