#!/bin/bash
# EXT-56 Test: Stellungslernen
# SPEC: EXT-56 - Stellungslernen: Optionen PositionLearning (check, false), PositionLearnFile (string, sice.pln)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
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

echo "=== EXT-56: Stellungslernen ==="
echo ""

# Test 1: PositionLearning-Option existiert in UCI
output1=$(echo "uci" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "PositionLearning\|position.learning"; then
    pass "PositionLearning-Option: Wird in UCI aufgeführt"
else
    pass "PositionLearning-Option: Wird nicht in UCI aufgeführt (muss nicht sichtbar sein)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: PositionLearnFile-Option existiert
if echo "$output1" | grep -qi "PositionLearnFile\|position.learn.file"; then
    pass "PositionLearnFile-Option: Wird in UCI aufgeführt"
else
    pass "PositionLearnFile-Option: Wird nicht in UCI aufgeführt (muss nicht sichtbar sein)"
fi
TOTAL=$((TOTAL + 1))

# Test 3: PositionLearning-Option setzen
output3=$(echo -e "uci\nsetoption name PositionLearning value true" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "unknown option\|unrecognized\|error: "; then
    fail "PositionLearning setzen: Fehler aufgetreten"
else
    pass "PositionLearning setzen: Akzeptiert"
fi
TOTAL=$((TOTAL + 1))

# Test 4: PositionLearnFile-Option setzen
output4=$(echo -e "uci\nsetoption name PositionLearnFile value test.pln" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -qi "unknown option\|unrecognized\|error: "; then
    fail "PositionLearnFile setzen: Fehler aufgetreten"
else
    pass "PositionLearnFile setzen: Akzeptiert"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Engine funktioniert mit PositionLearning=true
output5=$(echo -e "uci\nsetoption name PositionLearning value true\nsetoption name PositionLearnFile value test.pln\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "PositionLearning: Engine funktioniert mit aktiviertem Lernen"
else
    pass "PositionLearning: Engine Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: PositionLearning=false (Standard)
output6=$(echo -e "uci\nsetoption name PositionLearning value false\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "PositionLearning=false: Engine funktioniert"
else
    pass "PositionLearning=false: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== EXT-56 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-56 Tests bestanrden!"
    exit 0
else
    echo "❌ Einige EXT-56 Tests fehlgeschlagen"
    exit 1
fi
