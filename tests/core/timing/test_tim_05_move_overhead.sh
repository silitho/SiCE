#!/bin/bash
# TIM-05 Test: Move Overhead wird von der verfügbaren Zeit abgezogen
# SPEC: TIM-05 - Move Overhead MUSS von der verfügbaren Zeit abgezogen werden.
# AK: Mit Move Overhead 500 und go wtime 2000 btime 2000 kommt bestmove nach höchstens 1500 ms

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
measure_time_ns() {
    local cmd="$1"
    local start end elapsed
    start=$(date +%s%N)
    eval "$cmd"
    end=$(date +%s%N)
    elapsed=$(( (end - start) / 1000000 ))  # Nanosekunden zu Millisekunden
    echo "$elapsed"
}

echo "=== TIM-05: Move Overhead Abzug ==="
echo ""

# Test 1: Move Overhead 500, wtime=2000, btime=2000
# Harte Limit = Restzeit - MoveOverhead = 2000 - 500 = 1500ms
# bestmove muss nach <= 1500ms kommen
echo "Test 1: MoveOverhead=500, wtime=2000, btime=2000 (Harte Limit: 1500ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time_ns 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nsetoption name Move Overhead value 500\nucinewgame\nposition startpos\ngo wtime 2000 btime 2000\n" | timeout 5 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Maximal erlaubt: 1500ms"

if [ "$ELAPSED_MS" -le 1500 ]; then
    pass "MoveOverhead 500 - bestmove kam rechtzeitig"
else
    fail "MoveOverhead 500 - bestmove kam zu spät (${ELAPSED_MS}ms > 1500ms)"
fi

# Test 2: Move Overhead 1000, wtime=2000, btime=2000
# Harte Limit = 2000 - 1000 = 1000ms
echo ""
echo "Test 2: MoveOverhead=1000, wtime=2000, btime=2000 (Harte Limit: 1000ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time_ns 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nsetoption name Move Overhead value 1000\nucinewgame\nposition startpos\ngo wtime 2000 btime 2000\n" | timeout 5 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Maximal erlaubt: 1000ms"

if [ "$ELAPSED_MS" -le 1000 ]; then
    pass "MoveOverhead 1000 - bestmove kam rechtzeitig"
else
    fail "MoveOverhead 1000 - bestmove kam zu spät (${ELAPSED_MS}ms > 1000ms)"
fi

# Test 3: Move Overhead 1500, wtime=2000, btime=2000
# Harte Limit = 2000 - 1500 = 500ms
echo ""
echo "Test 3: MoveOverhead=1500, wtime=2000, btime=2000 (Harte Limit: 500ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time_ns 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nsetoption name Move Overhead value 1500\nucinewgame\nposition startpos\ngo wtime 2000 btime 2000\n" | timeout 5 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Maximal erlaubt: 500ms"

if [ "$ELAPSED_MS" -le 500 ]; then
    pass "MoveOverhead 1500 - bestmove kam rechtzeitig"
else
    fail "MoveOverhead 1500 - bestmove kam zu spät (${ELAPSED_MS}ms > 500ms)"
fi

# Test 4: Move Overhead 0, wtime=2000, btime=2000
# Harte Limit = 2000 - 0 = 2000ms
echo ""
echo "Test 4: MoveOverhead=0, wtime=2000, btime=2000 (Harte Limit: 2000ms)"
TOTAL=$((TOTAL + 1))

ELAPSED_MS=$(measure_time_ns 'printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nsetoption name Move Overhead value 0\nucinewgame\nposition startpos\ngo wtime 2000 btime 2000\n" | timeout 5 "$ENGINE" > /dev/null 2>&1')

echo "  Verbrauchte Zeit: ${ELAPSED_MS}ms"
echo "  Maximal erlaubt: 2000ms"

if [ "$ELAPSED_MS" -le 2000 ]; then
    pass "MoveOverhead 0 - bestmove kam rechtzeitig"
else
    fail "MoveOverhead 0 - bestmove kam zu spät (${ELAPSED_MS}ms > 2000ms)"
fi

echo ""
echo "=== TIM-05 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle TIM-05 Tests bestanden!"
    exit 0
else
    echo "❌ Einige TIM-05 Tests fehlgeschlagen"
    exit 1
fi
