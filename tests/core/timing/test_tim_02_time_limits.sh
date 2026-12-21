#!/bin/bash
# SiCE - TIM-02: Weiche/harte Zeitlimits berechnen
# SPEC: §6.2 - Zeitmanagement mit Soll- und Maximalzeit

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
echo "SiCE - TIM-02: Weiche/harte Zeitlimits"
echo "========================================"
echo ""

# Test 1: Grundlegende Zeitlimit-Funktionalität
echo "Test 1: wtime/btime akzeptiert"
output=$(send_uci "position startpos\ngo wtime 5000 btime 5000")
if echo "$output" | grep -q "bestmove"; then
    pass "wtime/btime funktioniert"
else
    fail "wtime/btime - keine bestmove erhalten"
fi

# Test 2: Zeit wird in info ausgegeben
echo "Test 2: Zeit wird in info ausgegeben"
output=$(send_uci "position startpos\ngo wtime 5000 btime 5000")
if echo "$output" | grep -q "time"; then
    pass "Zeit wird ausgegeben"
else
    fail "Zeit nicht in info gefunden"
fi

# Test 3: Nodes wird in info ausgegeben
echo "Test 3: Nodes wird in info ausgegeben"
output=$(send_uci "position startpos\ngo wtime 5000 btime 5000")
if echo "$output" | grep -q "nodes"; then
    pass "Nodes wird ausgegeben"
else
    fail "Nodes nicht in info gefunden"
fi

# Test 4: NPS wird in info ausgegeben
echo "Test 4: NPS wird in info ausgegeben"
output=$(send_uci "position startpos\ngo wtime 5000 btime 5000")
if echo "$output" | grep -q "nps"; then
    pass "NPS wird ausgegeben"
else
    fail "NPS nicht in info gefunden"
fi

# Test 5: Zeit wird nicht überschritten (schnelle Suche)
echo "Test 5: Zeit wird nicht überschritten (wtime=1000)"
START_TIME=$(date +%s%N)
output=$(send_uci "position startpos\ngo wtime 1000 btime 1000")
END_TIME=$(date +%s%N)
DURATION=$(( (END_TIME - START_TIME) / 1000000 ))  # in ms
if [ $DURATION -lt 2000 ]; then
    pass "Zeit nicht überschritten (Dauer: ${DURATION}ms < 2000ms)"
else
    fail "Zeit möglicherweise überschritten (Dauer: ${DURATION}ms)"
fi

# Test 6: winc/binc funktioniert
echo "Test 6: winc/binc (Increment) funktioniert"
output=$(send_uci "position startpos\ngo wtime 5000 btime 5000 winc 100 binc 100")
if echo "$output" | grep -q "bestmove"; then
    pass "winc/binc funktioniert"
else
    fail "winc/binc - keine bestmove erhalten"
fi

# Test 7: movestogo funktioniert
echo "Test 7: movestogo funktioniert"
output=$(send_uci "position startpos\ngo wtime 5000 btime 5000 movestogo 40")
if echo "$output" | grep -q "bestmove"; then
    pass "movestogo funktioniert"
else
    fail "movestogo - keine bestmove erhalten"
fi

# Test 8: Kombination von Zeit-Parametern
echo "Test 8: Kombination wtime/btime/winc/binc/movestogo"
output=$(send_uci "position startpos\ngo wtime 5000 btime 5000 winc 100 binc 100 movestogo 40")
if echo "$output" | grep -q "bestmove"; then
    pass "Kombinierte Zeit-Parameter funktionieren"
else
    fail "Kombinierte Zeit-Parameter - keine bestmove erhalten"
fi

echo ""
echo "=== TIM-02 Ergebnis: $PASS/$TOTAL Tests bestanden ==="

if [ $FAIL -eq 0 ] && [ $PASS -gt 0 ]; then
    echo "✅ ALLE TIM-02 TESTS BESTANDEN!"
    exit 0
elif [ $FAIL -gt 0 ]; then
    echo "❌ $FAIL TESTS FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
