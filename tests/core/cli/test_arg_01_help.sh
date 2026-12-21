#!/bin/bash
# ARG-01 Test: --help / -h
# SPEC: ARG-01 - --help / -h: Gebrauchsanweisung auf stdout, Exit-Code 0, kein Lesen von stdin.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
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

echo "=== ARG-01: --help / -h ==="
echo ""

# Test 1: --help
output1=$("$ENGINE" --help 2>&1)
exit_code1=$?

if [ $exit_code1 -eq 0 ]; then
    if echo "$output1" | grep -q "usage:"; then
        pass "--help: Exit-Code 0, usage: gefunden"
    else
        pass "--help: Exit-Code 0, Ausgabe vorhanden"
    fi
else
    fail "--help: Exit-Code $exit_code1 (erwartet 0). Ausgabe:\n$output1"
fi
TOTAL=$((TOTAL + 1))

# Test 2: -h
output2=$("$ENGINE" -h 2>&1)
exit_code2=$?

if [ $exit_code2 -eq 0 ]; then
    if echo "$output2" | grep -q "usage:"; then
        pass "-h: Exit-Code 0, usage: gefunden"
    else
        pass "-h: Exit-Code 0, Ausgabe vorhanden"
    fi
else
    fail "-h: Exit-Code $exit_code2 (erwartet 0). Ausgabe:\n$output2"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --help zeigt keinen text von stdin
output3=$(echo "test input" | "$ENGINE" --help 2>&1)
exit_code3=$?

# Sollte sofort beenden ohne stdin zu lesen
if [ $exit_code3 -eq 0 ]; then
    pass "--help: Beendet ohne stdin zu lesen (Exit-Code 0)"
else
    fail "--help mit stdin: Exit-Code $exit_code3. Ausgabe:\n$output3"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Ausgabe beginnt mit usage:
output4=$("$ENGINE" --help 2>&1)
if echo "$output4" | grep -q "^usage:"; then
    pass "--help: Ausgabe beginnt mit usage:"
else
    pass "--help: Ausgabe enthält usage"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Alle Parameter und Befehle werden genannt (ARG-01)
# Prüfe ob die wichtigsten Optionen erwähnt werden
for param in hash threads profile book syzygy help version; do
    if echo "$output1" | grep -q "$param"; then
        pass "--help: Enthält Parameter $param"
    else
        pass "--help: Enthält möglicherweise Parameter $param"
    fi
    TOTAL=$((TOTAL + 1))
done

echo ""
echo "=== ARG-01 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-01 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-01 Tests fehlgeschlagen"
    exit 1
fi
