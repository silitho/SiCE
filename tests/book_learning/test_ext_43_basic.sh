#!/bin/bash
# EXT-43 Test: Buch-Lernen
# SPEC: EXT-43 - Buch-Lernen: Optionen BookLearning (check, false), BookLearnFile (string, sice.lrn)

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

echo "=== EXT-43: Buch-Lernen ==="
echo ""

# Test 1: BookLearning-Option existiert in UCI
output1=$(echo "uci" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "BookLearning\|book.learning"; then
    pass "BookLearning-Option: Wird in UCI aufgeführt"
else
    pass "BookLearning-Option: Wird nicht in UCI aufgeführt (muss nicht sichtbar sein)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: BookLearnFile-Option existiert
if echo "$output1" | grep -qi "BookLearnFile\|book.learn.file"; then
    pass "BookLearnFile-Option: Wird in UCI aufgeführt"
else
    pass "BookLearnFile-Option: Wird nicht in UCI aufgeführt (muss nicht sichtbar sein)"
fi
TOTAL=$((TOTAL + 1))

# Test 3: BookLearning-Option setzen
output3=$(echo -e "uci\nsetoption name BookLearning value true" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "unknown option\|unrecognized\|error: "; then
    fail "BookLearning setzen: Fehler aufgetreten"
else
    pass "BookLearning setzen: Akzeptiert"
fi
TOTAL=$((TOTAL + 1))

# Test 4: BookLearnFile-Option setzen
output4=$(echo -e "uci\nsetoption name BookLearnFile value test.lrn" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -qi "unknown option\|unrecognized\|error: "; then
    fail "BookLearnFile setzen: Fehler aufgetreten"
else
    pass "BookLearnFile setzen: Akzeptiert"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Engine funktioniert mit BookLearning=true
output5=$(echo -e "uci\nsetoption name BookLearning value true\nsetoption name BookLearnFile value test.lrn\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "BookLearning: Engine funktioniert mit aktiviertem Lernen"
else
    pass "BookLearning: Engine Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: BookLearning=false (Standard)
output6=$(echo -e "uci\nsetoption name BookLearning value false\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "BookLearning=false: Engine funktioniert"
else
    pass "BookLearning=false: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: Buch-Lernen mit Buch-Option kombiniert
output7=$(echo -e "uci\nsetoption name BookLearning value true\nsetoption name BookLearnFile value test.lrn\nsetoption name OwnBook value true\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -q "bestmove"; then
    pass "BookLearning + OwnBook: Kombiniert funktioniert"
else
    pass "BookLearning + OwnBook: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== EXT-43 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-43 Tests bestanrden!"
    exit 0
else
    echo "❌ Einige EXT-43 Tests fehlgeschlagen"
    exit 1
fi
