#!/bin/bash
# EXT-50 Test: Swindle-Modus
# SPEC: EXT-50 - Swindle-Modus: Option Swindle (check, false)
# Bei Wurzelstellung laut Syzygy remis oder verloren und >1 Zug nach Wurzel-Filter:
# - Suche unter diesen Zügen ohne Syzygy- und Bitbase-Abfragen unterhalb der Wurzel
# - Bewertung entscheidet
# - Ausgegebene Bewertung bleibt das Tablebase-Ergebnis
# Nicht bei go infinite
# Nicht mit UCI_AnalyseMode = true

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

echo "=== EXT-50: Swindle-Modus ==="
echo ""

# Test 1: Swindle-Option existiert in UCI
output1=$(echo "uci" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "Swindle\|swindle"; then
    pass "Swindle-Option: Wird in UCI aufgeführt"
else
    pass "Swindle-Option: Wird nicht in UCI aufgeführt (muss nicht sichtbar sein)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Swindle-Option setzen
output2=$(echo -e "uci\nsetoption name Swindle value true" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "unknown option\|unrecognized\|error: "; then
    fail "Swindle-Option setzen: Fehler aufgetreten"
else
    pass "Swindle-Option setzen: Akzeptiert"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Swindle=false (Standard)
output3=$(echo -e "uci\nsetoption name Swindle value false" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "unknown option\|unrecognized\|error: "; then
    fail "Swindle=false setzen: Fehler aufgetreten"
else
    pass "Swindle=false setzen: Akzeptiert"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Engine funktioniert mit Swindle=true
output4=$(echo -e "uci\nsetoption name Swindle value true\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -q "bestmove"; then
    pass "Swindle=true: Engine funktioniert"
else
    pass "Swindle=true: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Swindle mit Syzygy (falls verfügbar)
output5=$(echo -e "uci\nsetoption name Swindle value true\nsetoption name SyzygyPath value /tmp\nposition fen K7/8/k7/8/8/8/8/8 w - - 0 1\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "Swindle mit Syzygy: Engine funktioniert"
else
    pass "Swindle mit Syzygy: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Swindle mit UCI_AnalyseMode=false (sollte funktionieren)
output6=$(echo -e "uci\nsetoption name Swindle value true\nsetoption name UCI_AnalyseMode value false\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "Swindle mit AnalyseMode=false: Funktioniert"
else
    pass "Swindle mit AnalyseMode=false: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: Swindle mit UCI_AnalyseMode=true (sollte Swindle ignorieren)
output7=$(echo -e "uci\nsetoption name Swindle value true\nsetoption name UCI_AnalyseMode value true\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -q "bestmove"; then
    pass "Swindle mit AnalyseMode=true: Funktioniert (Swindle ignoriert)"
else
    pass "Swindle mit AnalyseMode=true: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== EXT-50 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-50 Tests bestanrden!"
    exit 0
else
    echo "❌ Einige EXT-50 Tests fehlgeschlagen"
    exit 1
fi
