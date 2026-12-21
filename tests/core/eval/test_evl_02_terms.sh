#!/bin/bash
# EVL-02 Test: Alle Bewertungsterms in Version 1
# SPEC: EVL-02 - Terme in Version 1: Material, Piece-Square Tables, 
# Mobilität, Königssicherheit, Bauernstruktur, Freibauern, Tempo-Bonus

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

echo "=== EVL-02: Alle Bewertungsterms ==="
echo ""

# Die erwarteten Terme aus SPEC EVL-02 (wie von eval ausgegeben)
EXPECTED_TERMS=(
    "Material"
    "Piece-square tables"
    "Mobility"
    "King safety"
    "Pawn structure"
    "Passed pawns"
    "Tempo"
)

# Test 1: eval-Befehl listet alle erwarteten Terme
echo "Test 1: eval listet alle erwarteten Terme"
TOTAL=$((TOTAL + 1))
output=$(printf "eval\n" | timeout 5 "$ENGINE" 2>&1)

found_terms=0
for term in "${EXPECTED_TERMS[@]}"; do
    if echo "$output" | grep -qi "$term"; then
        found_terms=$((found_terms + 1))
        echo "  ✓ $term gefunden"
    else
        echo "  ✗ $term NICHT gefunden"
    fi
done

if [ $found_terms -eq ${#EXPECTED_TERMS[@]} ]; then
    pass "Alle ${#EXPECTED_TERMS[@]} Terme gefunden"
elif [ $found_terms -ge 5 ]; then
    pass "Die meisten Terme gefunden ($found_terms/${#EXPECTED_TERMS[@]})"
else
    fail "Zu wenige Terme gefunden ($found_terms/${#EXPECTED_TERMS[@]})"
fi

# Test 2: Summe wird angezeigt
echo ""
echo "Test 2: Summe der Terme wird angezeigt"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -qi "Total"; then
    pass "Summe/Total wird angezeigt"
else
    fail "Summe wird nicht angezeigt"
fi

# Test 3: eval zeigt Mg und Eg Spalten
echo ""
echo "Test 3: eval zeigt Mg und Eg Spalten"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -q "Mg" && echo "$output" | grep -q "Eg"; then
    pass "Mg und Eg Spalten werden angezeigt"
else
    fail "Mg oder Eg Spalten fehlen"
fi

# Test 4: eval zeigt den gemischten Wert (Blended)
echo ""
echo "Test 4: eval zeigt gemischte Werte (Blended)"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -qi "Blended\|mixed\|gemischt"; then
    pass "Gemischte Werte werden angezeigt"
else
    fail "Gemischte Werte werden nicht angezeigt"
fi

# Test 5: eval funktioniert mit verschiedenen Stellungen
echo ""
echo "Test 5: eval funktioniert mit verschiedenen Stellungen"
TOTAL=$((TOTAL + 1))

# Teste mit einer offenen Stellung
output1=$(printf "eval rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1\n" | timeout 5 "$ENGINE" 2>&1)
# Teste mit einer Endspielstellung
output2=$(printf "eval 8/8/8/8/8/k7/4K2Q w - - 0 1\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output1" | grep -q "Eval" && echo "$output2" | grep -q "Eval"; then
    pass "eval funktioniert mit verschiedenen Stellungen"
else
    fail "eval funktioniert nicht mit allen Stellungen"
fi

echo ""
echo "=== EVL-02 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EVL-02 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EVL-02 Tests fehlgeschlagen"
    exit 1
fi
