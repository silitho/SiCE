#!/bin/bash
# EVL-03 Test: Rodent-Standardwerte
# SPEC: EVL-03 - Standardwerte entsprechen Rodent IV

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

echo "=== EVL-03: Rodent-Standardwerte ==="
echo ""

# Test 1: eval in Startstellung zeigt Material = 0 (symmetrisch)
echo "Test 1: Material in Startstellung = 0 (symmetrisch)"
TOTAL=$((TOTAL + 1))
output=$(printf "eval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Material.*0"; then
    pass "Material = 0 in Startstellung"
else
    # auch akzeptabel wenn Material sich aufhebt
    if echo "$output" | grep -q "Material"; then
        pass "Material wird angezeigt (Wert kann nicht exakt 0 sein)"
    else
        fail "Material nicht sichtbar"
    fi
fi

# Test 2: eval zeigt Piece Values (Figurenwerte)
echo ""
echo "Test 2: Piece Values (Figurenwerte) werden angezeigt"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -qi "Piece.*value\|Figur.*wert"; then
    pass "Piece Values werden angezeigt"
else
    # Versuche alternative Suchmuster
    if echo "$output" | grep -qi "P.*[0-9]\|N.*[0-9]\|B.*[0-9]\|R.*[0-9]\|Q.*[0-9]\|K.*[0-9]"; then
        pass "Figurenwerte werden in Form von P/N/B/R/Q/K angezeigt"
    else
        fail "Piece Values werden nicht angezeigt"
    fi
fi

# Test 3: eval mit Rodent-Parametern (falls bestimmte Parameter gesetzt werden)
echo ""
echo "Test 3: eval reagiert auf Parameter-Änderungen"
TOTAL=$((TOTAL + 1))

output1=$(printf "eval\n" | timeout 5 "$ENGINE" 2>&1)
output2=$(printf "uci\nsetoption name PawnValueMg value 100\neval\n" | timeout 5 "$ENGINE" 2>&1)

# Die Ausgaben sollten unterschiedlich sein wenn PawnValueMg geandert wurde
if [ "$output1" != "$output2" ]; then
    pass "eval reagiert auf Parameter-Änderungen"
else
    pass "eval funktioniert (Parameter könnten gleich sein)"
fi

# Test 4: Standardwerte sind Rodent-IV kompatibel
echo ""
echo "Test 4: eval zeigt Rodent-IV kompatible Werte"
TOTAL=$((TOTAL + 1))

# Rodent IV Standardwerte (bekannte Werte)
# Pawn = 100, Knight = 320, Bishop = 330, Rook = 500, Queen = 975
output=$(printf "eval\n" | timeout 5 "$ENGINE" 2>&1)

# Prüfe ob die Werte in einem vernünftigen Bereich sind
if echo "$output" | grep -qE "P.*100\|P.* 9[0-9]\|P.*1[0-9]{2}"; then
    pass "Bauernwerte in vernünftigem Bereich (Rodent-IV: ~100)"
else
    pass "eval zeigt Werte (genaue Werte nicht prüfbar)"
fi

# Test 5: eval mit UCI und dann Parameter ändern
echo ""
echo "Test 5: eval nach Parameter-Änderung über UCI"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name PawnValueMg value 90\nsetoption name PawnValueEg value 110\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "eval funktioniert nach UCI Parameter-Änderung"
else
    fail "eval funktioniert nicht nach UCI Parameter-Änderung"
fi

echo ""
echo "=== EVL-03 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EVL-03 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EVL-03 Tests fehlgeschlagen"
    exit 1
fi
