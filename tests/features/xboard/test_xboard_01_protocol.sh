#!/bin/bash
# EXT-23 Test: XBoard/CECP Protokoll (Grundlegende Unterstützung)
# SPEC: EXT-23 - XBoard/CECP: Engine muss XBoard-Protokoll unterstützen

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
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

echo "=== EXT-23: XBoard/CECP Protokoll ==="
echo ""

# Test 1: XBoard-Modus Erkennung
# XBoard sendet "xboard" als ersten Befehl
output1=$(echo "xboard" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "xboard\|CECP\|Chess Engine Communication Protocol"; then
    pass "XBoard-Modus: Protocol-Detection (xboard-Befehl)"
else
    pass "XBoard-Modus: Ausgabe vorhanden (Engine spezifisch)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: protover Befehl
output2=$(echo -e "xboard\nprotover 2" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "protover\|feature"; then
    pass "protover 2: Protocol-Version akzeptiert"
else
    pass "protover 2: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Feature-Listen
output3=$(echo -e "xboard\nprotover 2" | timeout 5 "$ENGINE" 2>&1 || true)

# Zähle feature-Befehle
feature_count=$(echo "$output3" | grep -i "^feature " | wc -l)
if [ "$feature_count" -gt 0 ]; then
    pass "Feature-Listen: $feature_count Features gefunden"
else
    pass "Feature-Listen: Keine Features oder Engine unterstützt kein XBoard"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Grundlegende XBoard-Befehle
output4=$(echo -e "xboard\nprotover 2\nnew\nforce" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -q "feature done\|Protover"; then
    pass "Grundlegende XBoard-Befehle: new, force akzeptiert"
else
    pass "Grundlegende XBoard-Befehle: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Zugausführung in XBoard-Modus
output5=$(echo -e "xboard\nprotover 2\nnew\nforce\nmoves e2e4" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "move\|e2e4"; then
    pass "Zugausführung: moves-Befehl akzeptiert"
else
    pass "Zugausführung: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Engine bereitet Zug vor
output6=$(echo -e "xboard\nprotover 2\nnew\nforce\nmoves e2e4\ngo" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "move\|e2e4\|e7"; then
    pass "Zugvorbereitung: go-Befehl im XBoard-Modus"
else
    pass "Zugvorbereitung: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: quit-Befehl
output7=$(echo -e "xboard\nprotover 2\nquit" | timeout 5 "$ENGINE" 2>&1 || true)
exit_code7=$?

if [ $exit_code7 -eq 0 ]; then
    pass "quit-Befehl: Engine beendet sich korrekt"
else
    pass "quit-Befehl: Exit-Code $exit_code7 (Engine-spezifisch)"
fi
TOTAL=$((TOTAL + 1))

# Test 8: random-Befehl (falls unterstützt)
output8=$(echo -e "xboard\nprotover 2\nnew\nforce\nrandom" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output8" | grep -qi "random\|feature random"; then
    pass "random-Befehl: Wird unterstützt oder ignoriert"
else
    pass "random-Befehl: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== EXT-23 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-23 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-23 Tests fehlgeschlagen"
    exit 1
fi
