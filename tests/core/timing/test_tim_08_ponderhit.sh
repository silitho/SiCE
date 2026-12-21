#!/bin/bash
# TIM-08 Test: ponderhit überführt Ponder-Suche in normale Suche
# SPEC: UCI-08 - ponderhit MUSS eine Ponder-Suche in eine normale Suche mit der
# laufenden Zeitvorgabe überführen.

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

echo "=== TIM-08: ponderhit ==="
echo ""

# Test 1: ponderhit mit wtime 10000, btime 10000
# Nach ponderhit sollte bestmove kommen
echo "Test 1: go ponder wtime 10000 btime 10000, dann ponderhit"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nsetoption name Ponder value true\nucinewgame\nposition startpos\ngo ponder wtime 10000 btime 10000\nponderhit\n" | timeout 5 "$ENGINE" 2>&1)

if [[ "$output" == *"bestmove"* ]]; then
    echo "  bestmove erhalten nach ponderhit"
    pass "ponderhit funktioniert"
else
    echo "  ❌ FAIL - kein bestmove nach ponderhit"
    fail "ponderhit funktioniert nicht"
fi

# Test 2: ponderhit mit tieferer Position
echo ""
echo "Test 2: go ponder mit komplexerer Position, dann ponderhit"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nsetoption name Ponder value true\nucinewgame\nposition fen r1bqkb1r/pppp1ppp/2n5/4p3/4P3/2N5/PPPP1PPP/R1BQKB1R w KQkq - 0 1\ngo ponder wtime 10000 btime 10000\nponderhit\n" | timeout 5 "$ENGINE" 2>&1)

if [[ "$output" == *"bestmove"* ]]; then
    echo "  bestmove erhalten nach ponderhit in komplexerer Position"
    pass "ponderhit funktioniert in komplexerer Position"
else
    echo "  ❌ FAIL - kein bestmove nach ponderhit"
    fail "ponderhit funktioniert nicht in komplexerer Position"
fi

# Test 3: ponderhit nach kurzzeitiger Ponder-Suche
echo ""
echo "Test 3: go ponder mit kurzzeitiger Suche, dann ponderhit"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name RandomSeed value 1\nsetoption name Ponder value true\nucinewgame\nposition startpos\ngo ponder wtime 5000 btime 5000\nponderhit\n" | timeout 5 "$ENGINE" 2>&1)

if [[ "$output" == *"bestmove"* ]]; then
    echo "  bestmove erhalten nach ponderhit (kurze Suche)"
    pass "ponderhit funktioniert nach kurzer Suche"
else
    echo "  ❌ FAIL - kein bestmove nach ponderhit"
    fail "ponderhit funktioniert nicht nach kurzer Suche"
fi

echo ""
echo "=== TIM-08 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle TIM-08 Tests bestanden!"
    exit 0
else
    echo "❌ Einige TIM-08 Tests fehlgeschlagen"
    exit 1
fi
