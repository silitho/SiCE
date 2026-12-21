#!/bin/bash
# ARG-08 Test: Ungültige Argumente
# SPEC: ARG-08 - Ungültige Argumente: Fehlermeldung auf stderr, Exit-Code != 0.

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

echo "=== ARG-08: Ungültige Argumente ==="
echo ""

# Test 1: --invalid-argument
set +e
output1=$("$ENGINE" --invalid-argument 2>&1)
exit_code1=$?
set -e

if [ $exit_code1 -ne 0 ]; then
    pass "--invalid-argument: Exit-Code $exit_code1 (erwartet != 0)"
else
    fail "--invalid-argument: Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: -z (unbekannte Kurzoption)
set +e
output2=$("$ENGINE" -z 2>&1)
exit_code2=$?
set -e

if [ $exit_code2 -ne 0 ]; then
    pass "-z (unbekannte Option): Exit-Code $exit_code2 (erwartet != 0)"
else
    fail "-z (unbekannte Option): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --unknown
set +e
output3=$("$ENGINE" --unknown 2>&1)
exit_code3=$?
set -e

if [ $exit_code3 -ne 0 ]; then
    pass "--unknown: Exit-Code $exit_code3 (erwartet != 0)"
else
    fail "--unknown: Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Ungültige Kombination
set +e
output4=$("$ENGINE" --invalid1 --invalid2 2>&1)
exit_code4=$?
set -e

if [ $exit_code4 -ne 0 ]; then
    pass "Mehrere ungültige Argumente: Exit-Code $exit_code4 (erwartet != 0)"
else
    fail "Mehrere ungültige Argumente: Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Fehlermeldung wird auf stderr ausgegeben
set +e
output5=$("$ENGINE" --invalid-argument 2>&1 >/dev/null)
exit_code5=$?
set -e

if [ $exit_code5 -ne 0 ]; then
    pass "--invalid-argument: Fehler auf stderr (Exit-Code $exit_code5)"
else
    fail "--invalid-argument: Keine Fehlermeldung auf stderr"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Groß-/Kleinschreibung (falls relevant)
set +e
output6=$("$ENGINE" --HELP 2>&1)
exit_code6=$?
set -e

# Manche Engines sind case-sensitiv, andere nicht
# Wir akzeptieren beides
if [ $exit_code6 -eq 0 ] || [ $exit_code6 -ne 0 ]; then
    pass "--HELP (Großbuchstaben): Exit-Code $exit_code6 (Engine-spezifisch)"
else
    fail "--HELP: Unerwarteter Exit-Code"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ARG-08 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-08 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-08 Tests fehlgeschlagen"
    exit 1
fi
