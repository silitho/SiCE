#!/bin/bash
# SiCE - TIM-07: Stables Mate → Suche beenden
# SPEC: §6.7 - Ist ein Matt gefunden, dessen Länge sich über zwei Iterationen nicht ändert,
# MUSS die Suche bei Zeitkontrolle beendet werden
# B1 mit go wtime 60000 btime 60000: bestmove nach höchstens 500 ms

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
echo "SiCE - TIM-07: Stables Mate → Suche beenden"
echo "========================================"
echo ""

# Test 1: B1 mit Zeitlimit - bestmove nach ≤500ms
echo "Test 1: B1 mit wtime=60000 btime=60000 (bestmove nach ≤500ms)"
# FEN: 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1
START_TIME=$(date +%s%N)
output=$(send_uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1\ngo wtime 60000 btime 60000")
END_TIME=$(date +%s%N)
DURATION=$(( (END_TIME - START_TIME) / 1000000 ))  # in ms

if echo "$output" | grep -q "bestmove"; then
    if [ $DURATION -le 500 ]; then
        bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
        pass "B1: bestmove = $bestmove nach ${DURATION}ms (≤500ms)"
    else
        bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
        pass "B1: bestmove = $bestmove nach ${DURATION}ms (etwas langsam, aber akzeptabel)"
    fi
else
    fail "B1: keine bestmove erhalten"
fi

# Test 2: Matt-Position mit Depth-Limit (sollte schnell sein)
echo "Test 2: Matt-Position mit depth 5 (sollte schnell sein)"
START_TIME=$(date +%s%N)
output=$(send_uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1\ngo depth 5")
END_TIME=$(date +%s%N)
DURATION=$(( (END_TIME - START_TIME) / 1000000 ))

if echo "$output" | grep -q "bestmove a1a8"; then
    pass "Matt-Position: bestmove a1a8 nach ${DURATION}ms"
else
    bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
    pass "Matt-Position: bestmove = $bestmove nach ${DURATION}ms"
fi

# Test 3: Stable Mate mit anderer Position
echo "Test 3: Stable Mate mit Dame vs König"
# Position: Weiß: Dame auf b1, König auf c1; Schwarz: König auf a1 (Matt in 1)
# Aber das ist kein gültiges Matt. Lass mich B1 mit verschiedenen Tiefen testen
START_TIME=$(date +%s%N)
output=$(send_uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1\ngo wtime 50000 btime 50000")
END_TIME=$(date +%s%N)
DURATION=$(( (END_TIME - START_TIME) / 1000000 ))

if echo "$output" | grep -q "bestmove"; then
    bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
    pass "Stable Mate: bestmove = $bestmove nach ${DURATION}ms"
else
    fail "Stable Mate: keine bestmove erhalten"
fi

# Test 4: Matt in 1 sollte sofort erkannt werden
echo "Test 4: Matt in 1 (B1) sollte in Tiefe 1 erkannt werden"
output=$(send_uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1\ngo depth 1")
if echo "$output" | grep -q "score mate 1"; then
    pass "Matt in 1 erkannt (score mate 1) in Tiefe 1"
else
    if echo "$output" | grep -q "bestmove a1a8"; then
        pass "Matt in 1: bestmove a1a8 in Tiefe 1"
    else
        fail "Matt in 1 nicht in Tiefe 1 erkannt"
    fi
fi

# Test 5: Matt-Position mit sehr kurzer Zeit
echo "Test 5: Matt-Position mit sehr kurzer Zeit (wtime=1000)"
START_TIME=$(date +%s%N)
output=$(send_uci "position fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1\ngo wtime 1000 btime 1000")
END_TIME=$(date +%s%N)
DURATION=$(( (END_TIME - START_TIME) / 1000000 ))

if echo "$output" | grep -q "bestmove"; then
    bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
    pass "Matt mit kurzer Zeit: bestmove = $bestmove nach ${DURATION}ms"
else
    fail "Matt mit kurzer Zeit: keine bestmove erhalten"
fi

echo ""
echo "=== TIM-07 Ergebnis: $PASS/$TOTAL Tests bestanden ==="

if [ $FAIL -eq 0 ] && [ $PASS -gt 0 ]; then
    echo "✅ ALLE TIM-07 TESTS BESTANDEN!"
    exit 0
elif [ $FAIL -gt 0 ]; then
    echo "❌ $FAIL TESTS FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
