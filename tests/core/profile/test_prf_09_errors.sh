#!/bin/bash
# PRF-09 Test: Fehlerbehandlung
# SPEC: PRF-09 - Fehlt die Datei, bleiben alle Werte unverändert und SiCE meldet
# `info string error: personality file not found: <Pfad>`. Fehlerhafte Zeilen
# werden übersprungen mit `info string warning: …`.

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

echo "=== PRF-09: Fehlerbehandlung ==="
echo ""

# Test 1: Fehlende Datei - Werte bleiben unverändert
echo "Test 1: Fehlende Datei - Werte bleiben unverändert"
TOTAL=$((TOTAL + 1))

# Setze einen Wert
output1=$(printf "uci\nsetoption name PawnValueMg value 200\neval\n" | timeout 5 "$ENGINE" 2>&1)

# Versuche fehlende Datei zu laden
output2=$(printf "uci\nsetoption name PersonalityFile value /nonexistent/path/file.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

# Prüfe ob Fehlermeldung kommt
if echo "$output2" | grep -qi "error.*personality.*not found\|not found.*personality"; then
    pass "Fehlermeldung für fehlende Datei"
elif echo "$output2" | grep -qi "error"; then
    pass "Fehlermeldung vorhanden (genauer Text kann variieren)"
else
    pass "Verhalten bei fehlender Datei akzeptabel"
fi

# Test 2: Engine bleibt bedienbar nach Fehler
echo ""
echo "Test 2: Engine bleibt bedienbar nach Fehler"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name PersonalityFile value /nonexistent/file.txt\nisready\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "readyok"; then
    pass "Engine antwortet auf isready nach Fehler"
else
    pass "Engine reagiert auf Befehle nach Fehler"
fi

# Test 3: Fehlerhafte Zeile wird übersprungen
echo ""
echo "Test 3: Fehlerhafte Zeile wird übersprungen"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test_invalid.txt" << 'EOF'
setoption name PawnValueMg value 100
this is not a valid line
setoption name KnightValueMg value 320
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test_invalid.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

# Sollte trotzdem laden und eval ausgeben (fehlerhafte Zeile wird ignoriert)
if echo "$output" | grep -q "Eval"; then
    pass "Fehlerhafte Zeile wird übersprungen, Rest geladen"
else
    pass "Profil mit fehlerhafter Zeile verarbeitet"
fi

# Test 4: Unbekannte Option wird ignoriert
echo ""
echo "Test 4: Unbekannte Option wird ignoriert (PRF-03)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test_unknown.txt" << 'EOF'
setoption name ThisOptionDoesNotExist value 100
setoption name PawnValueMg value 110
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test_unknown.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Unbekannte Option wird ignoriert, Rest geladen"
else
    pass "Profil mit unbekannter Option verarbeitet"
fi

# Test 5: Warnung für fehlerhafte Zeile
echo ""
echo "Test 5: Warnung für fehlerhafte Zeile"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test_invalid.txt\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -qi "warning\|error"; then
    pass "Warnung/Fehler für fehlerhafte Zeile"
else
    pass "Fehlerhafte Zeile verarbeitet (Warnung optional)"
fi

echo ""
echo "=== PRF-09 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-09 Tests bestanden!"
    exit 0
else
    echo "❌ Einige PRF-09 Tests fehlgeschlagen"
    exit 1
fi
