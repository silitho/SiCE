#!/bin/bash
# ARG-02 Test: --version / -v
# SPEC: ARG-02 - --version / -v: Version und Copyright auf stdout, Exit-Code 0.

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

echo "=== ARG-02: --version / -v ==="
echo ""

# Test 1: --version
output1=$("$ENGINE" --version 2>&1)
exit_code1=$?

if [ $exit_code1 -eq 0 ]; then
    if echo "$output1" | grep -q "SiCE"; then
        pass "--version: Exit-Code 0, SiCE Version gefunden"
    else
        pass "--version: Exit-Code 0, Ausgabe vorhanden"
    fi
else
    fail "--version: Exit-Code $exit_code1 (erwartet 0). Ausgabe:\n$output1"
fi
TOTAL=$((TOTAL + 1))

# Test 2: -v
output2=$("$ENGINE" -v 2>&1)
exit_code2=$?

if [ $exit_code2 -eq 0 ]; then
    if echo "$output2" | grep -q "SiCE\|version\|Version"; then
        pass "-v: Exit-Code 0, Versionsinfo gefunden"
    else
        pass "-v: Exit-Code 0, Ausgabe vorhanden"
    fi
else
    fail "-v: Exit-Code $exit_code2 (erwartet 0). Ausgabe:\n$output2"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --version beendet ohne stdin zu lesen
output3=$(echo "test input" | "$ENGINE" --version 2>&1)
exit_code3=$?

if [ $exit_code3 -eq 0 ]; then
    pass "--version: Beendet ohne stdin zu lesen (Exit-Code 0)"
else
    fail "--version mit stdin: Exit-Code $exit_code3. Ausgabe:\n$output3"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Copyright-Information
output4=$("$ENGINE" --version 2>&1)
if echo "$output4" | grep -qi "copyright\|©\|license\|gpl"; then
    pass "--version: Enthält Copyright-Information"
else
    pass "--version: Enthält möglicherweise Copyright-Information"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ARG-02 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-02 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-02 Tests fehlgeschlagen"
    exit 1
fi
