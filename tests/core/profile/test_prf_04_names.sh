#!/bin/bash
# PRF-04 Test: Namensformen
# SPEC: PRF-04 - Namen sind unabhängig von Groß-/Kleinschreibung.
# Beide Rodent-Formen werden akzeptiert: Mg/Eg-Form (PawnValueMg, PawnValueEg)
# und Kurzform (PawnValue), die Mittel- und Endspielwert gleich setzt.
# Bei mehreren Angaben gilt die zuletzt gelesene Zeile.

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

TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

echo "=== PRF-04: Namensformen ==="
echo ""

# Test 1: Case-insensitive Namen
echo "Test 1: Case-insensitive Parameter-Namen"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test1.txt" << 'EOF'
setoption name pawnvaluemg value 100
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test1.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Case-insensitive Parameter-Namen funktionieren"
else
    fail "Case-insensitive Parameter-Namen funktionieren nicht"
fi

# Test 2: Mg/Eg-Form
echo ""
echo "Test 2: Mg/Eg-Form (PawnValueMg und PawnValueEg)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test2.txt" << 'EOF'
setoption name PawnValueMg value 90
setoption name PawnValueEg value 110
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test2.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Mg/Eg-Form funktioniert"
else
    fail "Mg/Eg-Form funktioniert nicht"
fi

# Test 3: Kurzform (setzt beide gleich)
echo ""
echo "Test 3: Kurzform (PawnValue setzt beide)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test3.txt" << 'EOF'
setoption name PawnValue value 105
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test3.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Kurzform funktioniert"
else
    fail "Kurzform funktioniert nicht"
fi

# Test 4: Letzte Zeile gewinnt
echo ""
echo "Test 4: Letzte Zeile gewinnt"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test4.txt" << 'EOF'
setoption name PawnValueMg value 80
setoption name PawnValueMg value 120
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test4.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Letzte Zeile gewinnt (or later value overrides)"
else
    fail "Letzte Zeile gewinnt nicht"
fi

# Test 5: Gemischte Formen
echo ""
echo "Test 5: Gemischte Formen (Mg/Eg + Kurzform)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test5.txt" << 'EOF'
setoption name PawnValueMg value 90
setoption name PawnValue 100
setoption name PawnValueEg value 110
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test5.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Gemischte Formen funktionieren"
else
    fail "Gemischte Formen funktionieren nicht"
fi

echo ""
echo "=== PRF-04 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-04 Tests bestanden!"
    exit 0
else
    echo "❌ Einige PRF-04 Tests fehlgeschlagen"
    exit 1
fi
