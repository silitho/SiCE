#!/bin/bash
# TIM-03 Test: movestogo Skalierung
# SPEC: TIM-03 - Mit movestogo n MUSS die Sollzeit ungefähr Restzeit / n sein
# AK: go wtime 30000 btime 30000 movestogo 10 → bestmove nach 1500-6000 ms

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

# Funktion zur Zeitmessung
measure_time() {
    local cmd="$1"
    local start end elapsed
    start=$(date +%s%N)
    eval "$cmd"
    end=$(date +%s%N)
    elapsed=$(( (end - start) / 1000000 ))  # Nanosekunden zu Millisekunden
    echo "$elapsed"
}

echo "=== TIM-03: movestogo Skalierung ==="
echo ""

# Test 1: movestogo 10 mit 30s Restzeit
# Sollzeit ≈ 30000 / 10 = 3000 ms
# Akzeptabel: 1500-6000 ms
echo "Test 1: movestogo 10, wtime=30000, btime=30000 (Sollzeit ~3000ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nucinewgame\nposition startpos\ngo wtime 30000 btime 30000 movestogo 10\n" | timeout 10 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Erwartet: 1500-6000ms"

if [ "$ELAPSED_MS" -ge 1500 ] && [ "$ELAPSED_MS" -le 6000 ]; then
    pass "movestogo 10 - Zeit im erwarteten Bereich"
else
    fail "movestogo 10 - Zeit außerhalb des Bereichs (${ELAPSED_MS}ms)"
fi

# Test 2: movestogo 40 mit 30s Restzeit
# Sollzeit ≈ 30000 / 40 = 750 ms
# Akzeptabel: 375-1500 ms
echo ""
echo "Test 2: movestogo 40, wtime=30000, btime=30000 (Sollzeit ~750ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nucinewgame\nposition startpos\ngo wtime 30000 btime 30000 movestogo 40\n" | timeout 10 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Erwartet: 375-1500ms"

if [ "$ELAPSED_MS" -ge 375 ] && [ "$ELAPSED_MS" -le 1500 ]; then
    pass "movestogo 40 - Zeit im erwarteten Bereich"
else
    fail "movestogo 40 - Zeit außerhalb des Bereichs (${ELAPSED_MS}ms)"
fi

# Test 3: movestogo 5 mit 30s Restzeit
# Sollzeit ≈ 30000 / 5 = 6000 ms
# Akzeptabel: 3000-12000 ms
echo ""
echo "Test 3: movestogo 5, wtime=30000, btime=30000 (Sollzeit ~6000ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nucinewgame\nposition startpos\ngo wtime 30000 btime 30000 movestogo 5\n" | timeout 15 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Erwartet: 3000-12000ms"

if [ "$ELAPSED_MS" -ge 3000 ] && [ "$ELAPSED_MS" -le 12000 ]; then
    pass "movestogo 5 - Zeit im erwarteten Bereich"
else
    fail "movestogo 5 - Zeit außerhalb des Bereichs (${ELAPSED_MS}ms)"
fi

# Test 4: movestogo 1 mit 30s Restzeit
# Sollzeit ≈ 30000 / 1 = 30000 ms
# Akzeptabel: 15000-30000 ms (harte Limits)
echo ""
echo "Test 4: movestogo 1, wtime=30000, btime=30000 (Sollzeit ~30000ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nucinewgame\nposition startpos\ngo wtime 30000 btime 30000 movestogo 1\n" | timeout 20 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Erwartet: 15000-30000ms"

if [ "$ELAPSED_MS" -ge 15000 ] && [ "$ELAPSED_MS" -le 30000 ]; then
    pass "movestogo 1 - Zeit im erwarteten Bereich"
else
    fail "movestogo 1 - Zeit außerhalb des Bereichs (${ELAPSED_MS}ms)"
fi

echo ""
echo "=== TIM-03 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle TIM-03 Tests bestanden!"
    exit 0
else
    echo "❌ Einige TIM-03 Tests fehlgeschlagen"
    exit 1
fi
