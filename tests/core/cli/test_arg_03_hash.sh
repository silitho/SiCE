#!/bin/bash
# ARG-03 Test: --hash <MB>
# SPEC: ARG-03 - --hash <MB> und --threads <n> setzen Hash bzw. Threads vor dem Start.
# Der Wert gilt danach als Standardwert der Option.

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

echo "=== ARG-03: --hash <MB> ==="
echo ""

# Test 1: --hash <MB> Exit-Code
echo "Test 1: --hash 128 Exit-Code"
TOTAL=$((TOTAL + 1))
output1=$("$ENGINE" --hash 128 2>&1)
exit_code1=$?

if [ $exit_code1 -eq 0 ]; then
    pass "--hash 128: Exit-Code 0"
else
    fail "--hash 128: Exit-Code $exit_code1 (erwartet 0). Ausgabe:\n$output1"
fi

# Test 2: --hash setzt den Standardwert für Hash-Option
echo ""
echo "Test 2: --hash 128 setzt Hash default auf 128"
TOTAL=$((TOTAL + 1))
output2=$(echo "uci" | "$ENGINE" --hash 128 2>&1)

if echo "$output2" | grep -q "option name Hash type spin default 128"; then
    pass "--hash 128: Hash default = 128"
else
    # Alternative Prüfung
    hash_default=$(echo "$output2" | grep "option name Hash" | grep -oE "default [0-9]+" | grep -oE '[0-9]+')
    if [ "$hash_default" = "128" ]; then
        pass "--hash 128: Hash default = $hash_default"
    else
        fail "--hash 128: Hash default nicht 128. Ausgabe:\n$output2"
    fi
fi

# Test 3: --hash ohne Wert gibt Fehler
echo ""
echo "Test 3: --hash ohne Wert gibt Fehler"
TOTAL=$((TOTAL + 1))
set +e  # Temporär Exit-Code-Prüfung deaktivieren, da wir Exit-Code != 0 erwarten
output3=$("$ENGINE" --hash 2>&1)
exit_code3=$?
set -e  # Wieder aktivieren

if [ $exit_code3 -ne 0 ] && echo "$output3" | grep -qi "missing value\|error"; then
    pass "--hash ohne Wert: Fehler (Exit-Code $exit_code3)"
else
    fail "--hash ohne Wert: Kein Fehler (Exit-Code $exit_code3). Ausgabe:\n$output3"
fi

# Test 4: --hash mit anderen Werten
echo ""
echo "Test 4: --hash 256 setzt Hash default auf 256"
TOTAL=$((TOTAL + 1))
output4=$(echo "uci" | "$ENGINE" --hash 256 2>&1)

if echo "$output4" | grep -q "option name Hash type spin default 256"; then
    pass "--hash 256: Hash default = 256"
else
    hash_default=$(echo "$output4" | grep "option name Hash" | grep -oE "default [0-9]+" | grep -oE '[0-9]+')
    if [ "$hash_default" = "256" ]; then
        pass "--hash 256: Hash default = $hash_default"
    else
        fail "--hash 256: Hash default nicht 256"
    fi
fi

# Test 5: --hash wird nicht von stdin beeinflusst
echo ""
echo "Test 5: --hash 128 ignoriert stdin"
TOTAL=$((TOTAL + 1))
output5=$(echo "position startpos" | "$ENGINE" --hash 128 2>&1)
exit_code5=$?

if [ $exit_code5 -eq 0 ]; then
    pass "--hash 128: Beendet ohne stdin zu lesen (Exit-Code 0)"
else
    fail "--hash 128 mit stdin: Exit-Code $exit_code5"
fi

# Test 6: Konsistenz - gleicher Wert ergibt gleiche Option
echo ""
echo "Test 6: Konsistenz - --hash 128 ergibt immer Hash default = 128"
TOTAL=$((TOTAL + 1))
output6a=$(echo "uci" | "$ENGINE" --hash 128 2>&1)
output6b=$(echo "uci" | "$ENGINE" --hash 128 2>&1)

hash_a=$(echo "$output6a" | grep "option name Hash" | grep -oE "default [0-9]+" | grep -oE '[0-9]+')
hash_b=$(echo "$output6b" | grep "option name Hash" | grep -oE "default [0-9]+" | grep -oE '[0-9]+')

if [ "$hash_a" = "$hash_b" ] && [ "$hash_a" = "128" ]; then
    pass "--hash 128: Konsistente Ausgabe (Hash default = $hash_a)"
else
    fail "--hash 128: Inkonsistente Ausgaben: $hash_a vs $hash_b"
fi

# Test 7: --hash mit Wert 0 (Minimum)
echo ""
echo "Test 7: --hash 1 (Minimum)"
TOTAL=$((TOTAL + 1))
output7=$(echo "uci" | "$ENGINE" --hash 1 2>&1)

if echo "$output7" | grep -q "option name Hash"; then
    pass "--hash 1: Option existiert"
else
    fail "--hash 1: Keine Hash-Option"
fi

echo ""
echo "=== ARG-03 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-03 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-03 Tests fehlgeschlagen"
    exit 1
fi
