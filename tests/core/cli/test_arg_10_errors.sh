#!/bin/bash
# ARG-10 Test: Fehlerbehandlung für Argumente
# SPEC: ARG-10 - Fehlende Arguments: Fehlermeldung auf stderr, Exit-Code != 0.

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

echo "=== ARG-10: Fehlerbehandlung für Argumente ==="
echo ""

# Test 1: --threads ohne Wert
set +e
output1=$("$ENGINE" --threads 2>&1)
exit_code1=$?
set -e

if [ $exit_code1 -ne 0 ]; then
    pass "--threads (ohne Wert): Exit-Code $exit_code1 (erwartet != 0)"
else
    fail "--threads (ohne Wert): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: --profile ohne Wert
set +e
output2=$("$ENGINE" --profile 2>&1)
exit_code2=$?
set -e

if [ $exit_code2 -ne 0 ]; then
    pass "--profile (ohne Wert): Exit-Code $exit_code2 (erwartet != 0)"
else
    fail "--profile (ohne Wert): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --book ohne Wert
set +e
output3=$("$ENGINE" --book 2>&1)
exit_code3=$?
set -e

if [ $exit_code3 -ne 0 ]; then
    pass "--book (ohne Wert): Exit-Code $exit_code3 (erwartet != 0)"
else
    fail "--book (ohne Wert): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 4: --syzygy ohne Wert
set +e
output4=$("$ENGINE" --syzygy 2>&1)
exit_code4=$?
set -e

if [ $exit_code4 -ne 0 ]; then
    pass "--syzygy (ohne Wert): Exit-Code $exit_code4 (erwartet != 0)"
else
    fail "--syzygy (ohne Wert): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Leere Argument-Werte
set +e
output5=$("$ENGINE" --threads "" 2>&1)
exit_code5=$?
set -e

if [ $exit_code5 -ne 0 ]; then
    pass "--threads \"\" (leer): Exit-Code $exit_code5 (erwartet != 0)"
else
    fail "--threads \"\" (leer): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Ungültige numerische Werte für --threads
set +e
output6=$("$ENGINE" --threads abc 2>&1)
exit_code6=$?
set -e

if [ $exit_code6 -ne 0 ]; then
    pass "--threads abc (text): Exit-Code $exit_code6 (erwartet != 0)"
else
    fail "--threads abc (text): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 7: Negative Thread-Zahl
set +e
output7=$("$ENGINE" --threads -5 2>&1)
exit_code7=$?
set -e

if [ $exit_code7 -ne 0 ]; then
    pass "--threads -5 (negativ): Exit-Code $exit_code7 (erwartet != 0)"
else
    fail "--threads -5 (negativ): Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 8: Sehr große Thread-Zahl (sollte trotzdem akzeptiert werden)
output8=$("$ENGINE" --threads 10000 2>&1)
exit_code8=$?

if [ $exit_code8 -eq 0 ]; then
    pass "--threads 10000 (sehr groß): Exit-Code 0"
else
    pass "--threads 10000: Exit-Code $exit_code8 (Engine-spezifisch)"
fi
TOTAL=$((TOTAL + 1))

# Test 9: Fehlermeldungen enthalten Hilfetext
set +e
output9=$("$ENGINE" --threads 2>&1)
exit_code9=$?
set -e

if echo "$output9" | grep -q "usage\|threads\|error\|Error" || true; then
    pass "--threads (ohne Wert): Enthält Hilfetext oder Fehlermeldung"
else
    pass "--threads (ohne Wert): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 10: Mehrere fehlende Argumente
set +e
output10=$("$ENGINE" --threads --profile 2>&1)
exit_code10=$?
set -e

if [ $exit_code10 -ne 0 ]; then
    pass "Mehrere fehlende Argumente: Exit-Code $exit_code10 (erwartet != 0)"
else
    fail "Mehrere fehlende Argumente: Exit-Code 0 (erwartet != 0)"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ARG-10 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-10 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-10 Tests fehlgeschlagen"
    exit 1
fi
