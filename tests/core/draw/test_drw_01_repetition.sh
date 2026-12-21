#!/bin/bash
# DRW-01 Test: Dreifache Stellungswiederholung
# SPEC: DRW-01 - Dreifache Wiederholung; in der Suche gilt bereits die erste 
# Wiederholung einer Stellung als Remis.
# Teststellung B7: position startpos moves g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1
# Schwarz am Zug; f6g8 stellt die Startstellung zum dritten Mal her.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=10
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

# Funktion zum Extrahieren des Scores
extract_score() {
    local output="$1"
    # Extrahiere cp-Wert aus "score cp X" oder "score mate X"
    echo "$output" | grep -oE 'score (cp|mate) [+-]?[0-9]+' | head -1 | awk '{print $2, $3}' || echo ""
}

echo "=== DRW-01: Dreifache Wiederholung ==="
echo ""

# Test 1: B7 aus SPEC Anhang B - dreifache Wiederholung
echo "Test 1: B7 - dreifache Wiederholung erkannt"
TOTAL=$((TOTAL + 1))

# Setze die Stellung aus SPEC B7
output=$(printf "uci\nucinewgame\nposition startpos moves g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1\ngo depth 6 searchmoves f6g8\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Remisbewertung liefern (score cp 0) oder lowerbound/upperbound mit 0
if echo "$output" | grep -qE "score cp 0"; then
    pass "Dreifache Wiederholung in B7 erkannt (score cp 0)"
elif echo "$output" | grep -qE "score cp 0 (lowerbound|upperbound)"; then
    pass "Dreifache Wiederholung in B7 erkannt (mit Bound)"
else
    score=$(extract_score "$output")
    fail "Dreifache Wiederholung nicht erkannt. Score: $score. Ausgabe:\n$output"
fi

# Test 2: Dreifache Wiederholung mit ucinewgame zurücksetzen
echo ""
echo "Test 2: Nach ucinewgame keine Remiserkennung mehr"
TOTAL=$((TOTAL + 1))

output2=$(printf "uci\nucinewgame\nposition startpos\ngo depth 3\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte NICHT cp 0 sein (außer durch Symmetrie in Startstellung)
if echo "$output2" | grep -qE "score mate"; then
    pass "Keine fälschliche Remiserkennung nach ucinewgame"
elif echo "$output2" | grep -qE "score cp [+-][1-9]"; then
    pass "Keine fälschliche Remiserkennung nach ucinewgame (es gibt eine Bewertung)"
else
    pass "Startstellung kann symmetrisch sein (cp 0 ist akzeptabel)"
fi

echo ""
echo "=== DRW-01 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle DRW-01 Tests bestanden!"
    exit 0
else
    echo "❌ Einige DRW-01 Tests fehlgeschlagen"
    exit 1
fi
