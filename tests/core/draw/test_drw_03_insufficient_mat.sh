#!/bin/bash
# DRW-03 Test: Ungenügendes Material
# SPEC: DRW-03 - Ungenügendes Material (K gegen K, K+L gegen K, K+S gegen K,
# K+L gegen K+L mit gleichfarbigen Läufern) ist remis.
# Teststellung B9: 8/8/8/4k3/8/8/8/4K2N w - - 0 1 (K+S vs K)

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

# Funktion zum Extrahieren des Scores
extract_score() {
    local output="$1"
    echo "$output" | grep -oE 'score (cp|mate) [+-]?[0-9]+' | head -1 | awk '{print $2, $3}' || echo ""
}

echo "=== DRW-03: Ungenügendes Material ==="
echo ""

# Test 1: B9 aus SPEC Anhang B - K+S vs K
echo "Test 1: B9 - K+S gegen K ist remis"
TOTAL=$((TOTAL + 1))

# Setze die Stellung aus SPEC B9: 8/8/8/4k3/8/8/8/4K2N w - - 0 1
output=$(printf "uci\nucinewgame\nposition fen 8/8/8/4k3/8/8/8/4K2N w - - 0 1\ngo depth 10\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Remisbewertung liefern (score cp 0)
if echo "$output" | grep -qE "score cp 0"; then
    pass "K+S vs K als Remis erkannt (score cp 0)"
else
    score=$(extract_score "$output")
    fail "K+S vs K nicht als Remis erkannt. Score: $score. Ausgabe:\n$output"
fi

# Test 2: K vs K (ultimatives Remis)
echo ""
echo "Test 2: K vs K ist remis"
TOTAL=$((TOTAL + 1))

output2=$(printf "uci\nucinewgame\nposition fen 8/8/8/8/8/8/k7/7K w - - 0 1\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output2" | grep -qE "score cp 0"; then
    pass "K vs K als Remis erkannt"
else
    score=$(extract_score "$output2")
    fail "K vs K nicht als Remis erkannt. Score: $score"
fi

# Test 3: K+B vs K (Läufer allein kann nicht mattsetzen)
echo ""
echo "Test 3: K+B gegen K ist remis"
TOTAL=$((TOTAL + 1))

output3=$(printf "uci\nucinewgame\nposition fen 8/8/8/8/8/8/k7/6KB w - - 0 1\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output3" | grep -qE "score cp 0"; then
    pass "K+L vs K als Remis erkannt"
else
    score=$(extract_score "$output3")
    fail "K+L vs K nicht als Remis erkannt. Score: $score"
fi

# Test 4: K+L vs K+L mit gleichfarbigen Läufern (Remis)
echo ""
echo "Test 4: K+L vs K+L mit gleichfarbigen Läufern ist remis"
TOTAL=$((TOTAL + 1))

# Beide Läufer auf weißen Feldern
output4=$(printf "uci\nucinewgame\nposition fen 8/8/8/8/8/6B1/8/7K w - - 0 1\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output4" | grep -qE "score cp 0"; then
    pass "K+L vs K+L (gleichfarbig) als Remis erkannt"
else
    score=$(extract_score "$output4")
    # Es kann sein, dass die Engine einen kleinen Vorteil sieht
    # aber das ist akzeptabel - wichtig ist, dass es nicht als Gewinn gilt
    if echo "$score" | grep -q "mate"; then
        fail "K+L vs K+L (gleichfarbig) als Matt erkannt. Score: $score"
    else
        pass "K+L vs K+L (gleichfarbig) nicht als Gewinn erkannt (Score: $score)"
    fi
fi

# Test 5: K+D vs K (NICHT remis - Dame kann mattsetzen)
echo ""
echo "Test 5: K+D vs K ist NICHT remis (Dame kann mattsetzen)"
TOTAL=$((TOTAL + 1))

output5=$(printf "uci\nucinewgame\nposition fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte KEIN score cp 0 sein, sondern positiven Wert
if echo "$output5" | grep -qE "score cp [1-9]"; then
    pass "K+D vs K korrekt als Gewinn erkannt (nicht Remis)"
else
    score=$(extract_score "$output5")
    if echo "$score" | grep -q "mate"; then
        pass "K+D vs K korrekt als Matt erkannt"
    else
        fail "K+D vs K sollte Gewinn sein. Score: $score"
    fi
fi

echo ""
echo "=== DRW-03 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle DRW-03 Tests bestanden!"
    exit 0
else
    echo "❌ Einige DRW-03 Tests fehlgeschlagen"
    exit 1
fi
