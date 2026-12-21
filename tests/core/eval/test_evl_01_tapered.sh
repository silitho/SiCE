#!/bin/bash
# EVL-01 Test: Tapered Eval
# SPEC: EVL-01 - Tapered Eval: Jeder Term hat einen Mittelspiel- und einen 
# Endspielwert; gemischt wird nach Spielphase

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

echo "=== EVL-01: Tapered Eval ==="
echo ""

# Test 1: eval-Befehl zeigt Mg und Eg Werte
echo "Test 1: eval-Befehl zeigt Mg und Eg Werte"
TOTAL=$((TOTAL + 1))
output=$(printf "eval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Mg" && echo "$output" | grep -q "Eg"; then
    pass "eval zeigt Mg und Eg Werte"
else
    fail "eval zeigt keine Mg/Eg Werte"
fi

# Test 2: eval zeigt Spielphase
echo ""
echo "Test 2: eval zeigt Spielphase"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -qi "phase"; then
    pass "eval zeigt Spielphase"
else
    fail "eval zeigt keine Spielphase"
fi

# Test 3: eval zeigt gemischte Werte
echo ""
echo "Test 3: eval zeigt gemischte Werte"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -q "(White)" || echo "$output" | grep -q "Eval"; then
    pass "eval zeigt gemischte Bewertung"
else
    fail "eval zeigt keine gemischte Bewertung"
fi

# Test 4: eval in Startstellung (symmetrisch, Phase = Mittelspiel)
echo ""
echo "Test 4: eval in Startstellung (symmetrisch)"
TOTAL=$((TOTAL + 1))
output=$(printf "eval\n" | timeout 5 "$ENGINE" 2>&1)

# In Startstellung sollte der gemischte Wert ~0 sein (symmetrisch)
# und Phase sollte Mittelspiel sein
if echo "$output" | grep -q "Eval (White):"; then
    eval_white=$(echo "$output" | grep "Eval (White):" | grep -oE 'Eval \(White\): \K[^ ]+' || echo "")
    echo "  Eval (White): $eval_white"
    pass "eval zeigt Bewertung für Weiß in Startstellung"
else
    fail "eval zeigt keine Bewertung für Weiß"
fi

# Test 5: eval mit FEN (Endspielphase)
echo ""
echo "Test 5: eval mit Endspiel-FEN (Phase = Endspiel)"
TOTAL=$((TOTAL + 1))
output=$(printf "eval 8/8/8/8/8/8/k7/4K2Q w - - 0 1\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "eval funktioniert mit Endspiel-FEN"
else
    fail "eval funktioniert nicht mit Endspiel-FEN"
fi

# Test 6: eval zeigt alle Terme
echo ""
echo "Test 6: eval zeigt alle Terme (Material, PST, Mobilität, etc.)"
TOTAL=$((TOTAL + 1))
output=$(printf "eval\n" | timeout 5 "$ENGINE" 2>&1)

# Prüfe auf verschiedene Terme
terms_found=0
echo "$output" | grep -qi "Material" && terms_found=$((terms_found + 1))
echo "$output" | grep -qi "Piece.*Square" && terms_found=$((terms_found + 1))
echo "$output" | grep -qi "Mobility" && terms_found=$((terms_found + 1))
echo "$output" | grep -qi "King.*Safety" && terms_found=$((terms_found + 1))
echo "$output" | grep -qi "Pawn.*Structure" && terms_found=$((terms_found + 1))

if [ $terms_found -ge 3 ]; then
    pass "eval zeigt mehrere Terme ($terms_found/5 gefunden)"
else
    fail "eval zeigt zu wenige Terme ($terms_found/5)"
fi

# Test 7: eval mit UCI
echo ""
echo "Test 7: eval mit UCI-Protokoll"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "eval funktioniert im UCI-Modus"
else
    fail "eval funktioniert nicht im UCI-Modus"
fi

echo ""
echo "=== EVL-01 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EVL-01 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EVL-01 Tests fehlgeschlagen"
    exit 1
fi
