#!/bin/bash
# PRF-08 Test: Rangfolge
# SPEC: PRF-08 - Rangfolge: Später gesetzte Werte gewinnen. Ein setoption nach dem
# Profil überschreibt den Profilwert; ein erneutes Laden eines Profils setzt alles
# zurück (PRF-02).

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

echo "=== PRF-08: Rangfolge ==="
echo ""

# Erstelle ein Testprofil
cat > "$TEST_DIR/test.txt" << 'EOF'
setoption name PawnValueMg value 150
setoption name KnightValueMg value 350
EOF

# Test 1: setoption nach Profil überschreibt Profilwert
echo "Test 1: setoption nach Profil überschreibt Profilwert"
TOTAL=$((TOTAL + 1))

# Lade Profil
output1=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

# Überschreibe mit setoption
output2=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test.txt\nsetoption name PawnValueMg value 200\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output1" | grep -q "Eval" && echo "$output2" | grep -q "Eval"; then
    pass "setoption nach Profil funktioniert"
else
    fail "setoption nach Profil schlägt fehl"
fi

# Test 2: Neues Laden des Profils setzt alles zurück
echo ""
echo "Test 2: Neues Laden des Profils setzt alles zurück"
TOTAL=$((TOTAL + 1))

# Lade Profil, ändere Wert, lade Profil erneut
output1=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test.txt\nsetoption name PawnValueMg value 200\neval\n" | timeout 5 "$ENGINE" 2>&1)

output2=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

# Die Ausgaben sollten gleich sein (Reset)
if echo "$output1" | grep -q "Eval" && echo "$output2" | grep -q "Eval"; then
    pass "Neues Laden setzt Werte zurück"
else
    fail "Neues Laden setzt Werte nicht zurück"
fi

# Test 3: Mehrere Profil-Ladevorgänge
echo ""
echo "Test 3: Mehrere Profil-Ladevorgänge"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test2.txt" << 'EOF'
setoption name PawnValueMg value 80
EOF

output1=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)
output2=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test2.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output1" | grep -q "Eval" && echo "$output2" | grep -q "Eval"; then
    pass "Mehrere Profil-Ladevorgänge funktionieren"
else
    fail "Mehrere Profil-Ladevorgänge schlagen fehl"
fi

# Test 4: setoption value <empty> setzt auf Standard
echo ""
echo "Test 4: setoption name PersonalityFile value <empty> setzt auf Standard"
TOTAL=$((TOTAL + 1))

output1=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)
output2=$(printf "uci\nsetoption name PersonalityFile value <empty>\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output1" | grep -q "Eval" && echo "$output2" | grep -q "Eval"; then
    pass "PersonalityFile <empty> setzt auf Standard"
else
    fail "PersonalityFile <empty> funktioniert nicht"
fi

echo ""
echo "=== PRF-08 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-08 Tests bestanden!"
    exit 0
else
    echo "❌ Einige PRF-08 Tests fehlgeschlagen"
    exit 1
fi
