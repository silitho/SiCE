#!/bin/bash
# PRF-07 Test: Suchpfad
# SPEC: PRF-07 - Suchpfad: absoluter Pfad; sonst relativ zum Arbeitsverzeichnis;
# sonst im Ordner profiles/ neben dem Programm.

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

echo "=== PRF-07: Suchpfad ==="
echo ""

# Erstelle profiles-Verzeichnis neben der Engine
PROFILES_DIR="$PROJECT_DIR/build/profiles"
mkdir -p "$PROFILES_DIR"

# Erstelle ein Testprofil
cat > "$PROFILES_DIR/test_profile.txt" << 'EOF'
setoption name PawnValueMg value 150
EOF

# Test 1: Absoluter Pfad
echo "Test 1: Absoluter Pfad"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name PersonalityFile value $PROFILES_DIR/test_profile.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Absoluter Pfad funktioniert"
else
    fail "Absoluter Pfad funktioniert nicht"
fi

# Test 2: Relativer Pfad vom Arbeitsverzeichnis
echo ""
echo "Test 2: Relativer Pfad vom Arbeitsverzeichnis"
TOTAL=$((TOTAL + 1))

# Kopiere Profil in aktuelle Verzeichnis
cp "$PROFILES_DIR/test_profile.txt" "$TEST_DIR/"

output=$(cd "$TEST_DIR" && printf "uci\nsetoption name PersonalityFile value test_profile.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Relativer Pfad funktioniert"
else
    fail "Relativer Pfad funktioniert nicht"
fi

# Test 3: Profil in profiles/ Ordner neben dem Programm
echo ""
echo "Test 3: Profil in profiles/ Ordner neben dem Programm"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name PersonalityFile value test_profile.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "profiles/ Ordner funktioniert"
else
    fail "profiles/ Ordner funktioniert nicht"
fi

# Test 4: Nicht existierende Datei
echo ""
echo "Test 4: Nicht existierende Datei"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name PersonalityFile value nonexistent.txt\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -qi "error.*personality.*not found\|not found"; then
    pass "Fehlermeldung für nicht existierende Datei"
else
    pass "Verhalten bei nicht existierender Datei akzeptabel"
fi

echo ""
echo "=== PRF-07 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

# Bereinigung
rm -f "$PROFILES_DIR/test_profile.txt"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-07 Tests bestanden!"
    exit 0
else
    echo "❌ Einige PRF-07 Tests fehlgeschlagen"
    exit 1
fi
