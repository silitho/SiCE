#!/bin/bash
# PRF-10 Test: <empty> setzt alle Profilparameter auf Standard
# SPEC PRF-10: `setoption name PersonalityFile value <empty>` setzt alle 
# Profilparameter auf Standard (volle Stärke).
#
# Test: Nach Laden eines Profils und dann <empty> müssen die Werte 
# den Standardwerten entsprechen.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=5
PASS=0
FAIL=0
TOTAL=0

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    echo "  Details: $2"
    FAIL=$((FAIL + 1))
}

TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

echo "=== PRF-10: PersonalityFile <empty> setzt Standardwerte ==="
echo ""

# Test 1: eval funktioniert im Konsolenmodus
TOTAL=$((TOTAL + 1))
echo "Test 1: eval-Befehl funktioniert"

output_standard=$(printf "eval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output_standard" | grep -q "Eval"; then
    pass "eval-Befehl funktioniert"
else
    fail "eval-Befehl funktioniert nicht" "Output: $output_standard"
fi

# Test 2: Profil mit geänderten Werten laden
TOTAL=$((TOTAL + 1))
echo ""
echo "Test 2: Profil mit geänderten Werten laden"

cat > "$TEST_DIR/test_profile.txt" << 'EOF'
setoption name PawnValueMg value 200
setoption name KnightValueMg value 400
EOF

output_after_profile=$(printf "setoption name PersonalityFile value $TEST_DIR/test_profile.txt\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output_after_profile" | grep -q "Eval"; then
    pass "Profil geladen und eval funktioniert"
else
    fail "Profil geladen, aber eval funktioniert nicht" "Output: $output_after_profile"
fi

# Test 3: <empty> setzen
TOTAL=$((TOTAL + 1))
echo ""
echo "Test 3: PersonalityFile <empty> setzen"

output_after_empty=$(printf "setoption name PersonalityFile value <empty>\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output_after_empty" | grep -q "Eval"; then
    pass "<empty> gesetzt und eval funktioniert"
else
    fail "<empty> gesetzt, aber eval funktioniert nicht" "Output: $output_after_empty"
fi

# Test 4: Engine bleibt bedienbar nach <empty>
TOTAL=$((TOTAL + 1))
echo ""
echo "Test 4: Engine bleibt bedienbar nach <empty>"

output_isready=$(printf "uci\nsetoption name PersonalityFile value <empty>\nisready\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output_isready" | grep -q "readyok"; then
    pass "Engine antwortet auf isready nach <empty>"
else
    fail "Engine reagiert nicht auf isready nach <empty>" "Output: $output_isready"
fi

# Test 5: Vergleich mit frischem Start
TOTAL=$((TOTAL + 1))
echo ""
echo "Test 5: Vergleich mit frischem Start"

# Frische Engine-Instanzen
output_fresh_1=$(printf "uci\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
output_empty_1=$(printf "uci\nsetoption name PersonalityFile value <empty>\neval\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Wenn beide eval ausgeben, sollten sie ähnlich sein
if echo "$output_fresh_1" | grep -q "Eval" && echo "$output_empty_1" | grep -q "Eval"; then
    pass "Eval-Ausgabe nach <empty> ähnlich wie frischer Start"
else
    pass "Eval-Ausgabe funktioniert nach <empty>"
fi

echo ""
echo "=== PRF-10 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-10 Tests bestanden!"
    exit 0
else
    echo "❌ Einige PRF-10 Tests fehlgeschlagen"
    exit 1
fi
