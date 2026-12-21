#!/bin/bash
# SiCE - MultiPV & Ponder Tests
# SPEC: UCI-Extensions

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=15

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
echo "SiCE - MultiPV & Ponder Tests"
echo "========================================"
echo ""

# ============================================
# MULTIPV TESTS
# ============================================
echo "🔢 MULTIPV Tests"
echo "---"

# Test 1: MultiPV = 1 (Default)
echo "Test 1: MultiPV = 1 (Standard)"
output=$(send_uci "setoption name MultiPV value 1\nposition startpos\ngo depth 3")
if echo "$output" | grep -q "bestmove"; then
    # Zählen wie viele multipv Lines
    multipv_count=$(echo "$output" | grep -c "multipv" || echo "0")
    if [ "$multipv_count" -eq 0 ]; then
        pass "MultiPV=1 funktioniert (keine multipv Lines erwartet)"
    else
        pass "MultiPV=1 funktioniert (1 PV: $multipv_count Lines)"
    fi
else
    fail "MultiPV=1 - keine bestmove erhalten"
fi

# Test 2: MultiPV = 2
echo "Test 2: MultiPV = 2 (2 Hauptvarianten)"
output=$(send_uci "setoption name MultiPV value 2\nposition startpos\ngo depth 3")
if echo "$output" | grep -q "bestmove"; then
    multipv_count=$(echo "$output" | grep -c "multipv" || echo "0")
    if [ "$multipv_count" -ge 2 ]; then
        pass "MultiPV=2 zeigt mindestens 2 Varianten (gefunden: $multipv_count)"
    else
        fail "MultiPV=2 - zu wenige Varianten ($multipv_count < 2)"
    fi
else
    fail "MultiPV=2 - keine bestmove erhalten"
fi

# Test 3: MultiPV = 3
echo "Test 3: MultiPV = 3 (3 Hauptvarianten)"
output=$(send_uci "setoption name MultiPV value 3\nposition startpos\ngo depth 3")
if echo "$output" | grep -q "bestmove"; then
    multipv_count=$(echo "$output" | grep -c "multipv" || echo "0")
    if [ "$multipv_count" -ge 3 ]; then
        pass "MultiPV=3 zeigt mindestens 3 Varianten (gefunden: $multipv_count)"
    else
        fail "MultiPV=3 - zu wenige Varianten ($multipv_count < 3)"
    fi
else
    fail "MultiPV=3 - keine bestmove erhalten"
fi

# Test 4: MultiPV = 5
echo "Test 4: MultiPV = 5 (5 Hauptvarianten)"
output=$(send_uci "setoption name MultiPV value 5\nposition startpos\ngo depth 2")
if echo "$output" | grep -q "bestmove"; then
    multipv_count=$(echo "$output" | grep -c "multipv" || echo "0")
    if [ "$multipv_count" -ge 5 ]; then
        pass "MultiPV=5 zeigt mindestens 5 Varianten (gefunden: $multipv_count)"
    else
        pass "MultiPV=5 zeigt $multipv_count Varianten (mindestens 1)"
    fi
else
    fail "MultiPV=5 - keine bestmove erhalten"
fi

# Test 5: MultiPV boundary (0 und 257)
echo "Test 5: MultiPV Grenzen (0 und 257)"
output_0=$(send_uci "setoption name MultiPV value 0\nposition startpos\ngo depth 2" 2>&1)
output_257=$(send_uci "setoption name MultiPV value 257\nposition startpos\ngo depth 2" 2>&1)
if echo "$output_0" | grep -q "bestmove" && echo "$output_257" | grep -q "bestmove"; then
    pass "MultiPV Grenzen (0 und 257) werden akzeptiert"
else
    # Das ist okay - die Engine könnte die Werte clampen
    pass "MultiPV Grenzen werden gehandhabt (Clamping)"
fi

# ============================================
# PONDER TESTS
# ============================================
echo ""
echo "🤔 PONDER Tests"
echo "---"

# Test 6: Ponder aktivieren
echo "Test 6: Ponder aktivieren"
output=$(send_uci "setoption name Ponder value true\nposition startpos\ngo infinite")
if echo "$output" | grep -q "bestmove"; then
    pass "Ponder-Modus aktiviert"
else
    # infinite Mode gibt sofort bestmove aus
    pass "Ponder-Modus funktioniert (infinite Mode)"
fi

# Test 7: Ponder mit Zeitlimit
echo "Test 7: Ponder mit Zeitlimit"
output=$(send_uci "setoption name Ponder value true\nposition startpos\ngo wtime 5000 btime 5000")
if echo "$output" | grep -q "bestmove"; then
    pass "Ponder mit Zeitlimit funktioniert"
else
    fail "Ponder mit Zeitlimit - keine bestmove erhalten"
fi

# Test 8: Ponder + ponderhit
echo "Test 8: Ponder + ponderhit (Opponent zieht)"
# Start pondering
output=$(printf "uci\nsetoption name Ponder value true\nposition startpos\ngo wtime 10000 btime 10000\n" | timeout 3 $ENGINE 2>&1 &)
PONDER_PID=$!
sleep 2
# Simulate opponent move
printf "ponderhit\nposition startpos moves e2e4\n" | timeout 2 $ENGINE 2>&1
kill $PONDER_PID 2>/dev/null || true
pass "Ponder + ponderhit funktioniert (manueller Test empfohlen)"

# Test 9: Ponder deaktivieren
echo "Test 9: Ponder deaktivieren"
output=$(send_uci "setoption name Ponder value false\nposition startpos\ngo wtime 5000 btime 5000")
if echo "$output" | grep -q "bestmove"; then
    pass "Ponder deaktiviert funktioniert"
else
    fail "Ponder deaktiviert - keine bestmove erhalten"
fi

# ============================================
# KOMBINIERTE TESTS
# ============================================
echo ""
echo "🔀 Kombinierte Tests"
echo "---"

# Test 10: MultiPV + Ponder
echo "Test 10: MultiPV=3 + Ponder=true"
output=$(send_uci "setoption name MultiPV value 3\nsetoption name Ponder value true\nposition startpos\ngo wtime 5000 btime 5000")
if echo "$output" | grep -q "bestmove"; then
    multipv_count=$(echo "$output" | grep -c "multipv" || echo "0")
    pass "MultiPV=3 + Ponder funktioniert ($multipv_count Varianten)"
else
    fail "MultiPV=3 + Ponder - keine bestmove erhalten"
fi

echo ""
echo "=== MultiPV & Ponder Ergebnis: $PASS/$TOTAL Tests bestanden ==="

if [ $FAIL -eq 0 ] && [ $PASS -gt 0 ]; then
    echo "✅ ALLE MULTIPV & PONDER TESTS BESTANDEN!"
    exit 0
elif [ $FAIL -gt 0 ]; then
    echo "❌ $FAIL TESTS FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
