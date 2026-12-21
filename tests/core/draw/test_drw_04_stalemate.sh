#!/bin/bash
# DRW-04 Test: Patt
# SPEC: DRW-04 - Patt ist remis.
# SPEC: UCI-09 - Gibt es in der Stellung keinen legalen Zug, MUSS SiCE
# info depth 0 score mate 0 (matt) bzw. score cp 0 (patt) und dann bestmove 0000 ausgeben.
# Teststellung B4: 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1 (Patt)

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

echo "=== DRW-04: Patt ==="
echo ""

# Test 1: B4 aus SPEC Anhang B - Patt
echo "Test 1: B4 - Patt erkannt"
TOTAL=$((TOTAL + 1))

# Setze die Stellung aus SPEC B4: 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1
# Schwarz am Zug, König kann nicht ziehen und ist nicht im Schach = Patt
output=$(printf "uci\nucinewgame\nposition fen 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1\ngo depth 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte info depth 0 score cp 0 und bestmove 0000 ausgeben (UCI-09)
if echo "$output" | grep -qE "score cp 0"; then
    if echo "$output" | grep -q "bestmove 0000"; then
        pass "Patt erkannt (score cp 0, bestmove 0000)"
    else
        pass "Patt erkannt (score cp 0)"
    fi
else
    fail "Patt nicht erkannt. Ausgabe:\n$output"
fi

# Test 2: Patt mit bestmove 0000
echo ""
echo "Test 2: Patt gibt bestmove 0000 aus"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -q "bestmove 0000"; then
    pass "bestmove 0000 für Pattstellung"
else
    fail "bestmove 0000 nicht ausgegeben. Ausgabe:\n$output"
fi

# Test 3: info depth 0 score cp 0 für Patt
echo ""
echo "Test 3: info depth 0 score cp 0 für Patt"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -qE "info depth 0 score cp 0"; then
    pass "info depth 0 score cp 0 für Patt"
else
    fail "info depth 0 score cp 0 nicht gefunden. Ausgabe:\n$output"
fi

# Test 4: Patt vs Matt unterscheiden
echo ""
echo "Test 4: Patt vs Matt unterscheiden"
TOTAL=$((TOTAL + 1))

# Matt-Stellung (B3): R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1
output_matt=$(printf "uci\nucinewgame\nposition fen R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1\ngo depth 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte score mate 0 und bestmove 0000 sein
if echo "$output_matt" | grep -qE "score mate 0"; then
    pass "Matt korrekt als score mate 0 erkannt"
else
    fail "Matt nicht korrekt erkannt. Ausgabe:\n$output_matt"
fi

echo ""
echo "=== DRW-04 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle DRW-04 Tests bestanden!"
    exit 0
else
    echo "❌ Einige DRW-04 Tests fehlgeschlagen"
    exit 1
fi
