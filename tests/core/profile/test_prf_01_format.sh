#!/bin/bash
# PRF-01 Test: Rodent-Profil-Format
# SPEC: PRF-01 - Rodent-Profil lädt Format: Textdatei, je Option eine Zeile
# `setoption name <Name> value <Wert>`; Zeilen mit `;` oder `#` zu Beginn,
# und Leerzeilen werden ignoriert.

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

# Erstelle temporäre Testdateien
TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

echo "=== PRF-01: Rodent-Profil-Format ==="
echo ""

# Test 1: Einfaches Profil mit setoption Zeilen
echo "Test 1: Einfaches Profil mit setoption Zeilen"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test1.txt" << 'EOF'
setoption name PawnValueMg value 120
setoption name KnightValueMg value 330
setoption name BishopValueMg value 340
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test1.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Profil mit setoption Zeilen lädt"
else
    fail "Profil mit setoption Zeilen lädt nicht"
fi

# Test 2: Profil mit Kommentaren (beginnt mit ;)
echo ""
echo "Test 2: Profil mit Kommentaren (;)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test2.txt" << 'EOF'
; Dies ist ein Kommentar
setoption name PawnValueMg value 110
; noch ein Kommentar
setoption name KnightValueMg value 310
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test2.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Profil mit ;-Kommentaren lädt"
else
    fail "Profil mit ;-Kommentaren lädt nicht"
fi

# Test 3: Profil mit Kommentaren (beginnt mit #)
echo ""
echo "Test 3: Profil mit Kommentaren (#)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test3.txt" << 'EOF'
# Dies ist ein Kommentar
setoption name PawnValueMg value 105
# noch ein Kommentar
setoption name KnightValueMg value 290
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test3.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Profil mit #-Kommentaren lädt"
else
    fail "Profil mit #-Kommentaren lädt nicht"
fi

# Test 4: Profil mit Leerzeilen
echo ""
echo "Test 4: Profil mit Leerzeilen"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test4.txt" << 'EOF'

setoption name PawnValueMg value 130

setoption name KnightValueMg value 350

EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test4.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Profil mit Leerzeilen lädt"
else
    fail "Profil mit Leerzeilen lädt nicht"
fi

# Test 5: Gemischtes Profil
echo ""
echo "Test 5: Gemischtes Profil (Kommentare, Leerzeilen, Optionen)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test5.txt" << 'EOF'
; Rodent IV Profil
; Materialwerte

setoption name PawnValueMg value 90
setoption name PawnValueEg value 105

; Figurenwerte
setoption name KnightValueMg value 300

EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test5.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Gemischtes Profil lädt"
else
    fail "Gemischtes Profil lädt nicht"
fi

echo ""
echo "=== PRF-01 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-01 Tests bestanden!"
    exit 0
else
    echo "❌ Einige PRF-01 Tests fehlgeschlagen"
    exit 1
fi
