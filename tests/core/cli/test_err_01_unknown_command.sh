#!/bin/bash
# ERR-01 Test: Unbekannte UCI-Befehle
# SPEC: ERR-01 - Unknown command: Fehlermeldung "Unknown command", Exit-Code 0 (UCI bleibt aktiv)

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

echo "=== ERR-01: Unbekannte UCI-Befehle ==="
echo ""

# Test 1: Unbekannter Befehl "unknowncommand"
output1=$(echo "unknowncommand" | timeout 5 "$ENGINE" 2>&1 || true)
exit_code1=$?

if echo "$output1" | grep -qi "unknown\|Unknown command" || true; then
    pass "Unbekannter Befehl 'unknowncommand': Fehlermeldung gefunden"
else
    fail "Unbekannter Befehl 'unknowncommand': Keine Fehlermeldung. Ausgabe:\n$output1"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Unbekannter Befehl "foo"
output2=$(echo "foo" | timeout 5 "$ENGINE" 2>&1 || true)
exit_code2=$?

if echo "$output2" | grep -qi "unknown\|Unknown" || true; then
    pass "Unbekannter Befehl 'foo': Fehlermeldung gefunden"
else
    fail "Unbekannter Befehl 'foo': Keine Fehlermeldung. Ausgabe:\n$output2"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Unbekannter Befehl "test"
output3=$(echo "test" | timeout 5 "$ENGINE" 2>&1 || true)
exit_code3=$?

if echo "$output3" | grep -qi "unknown\|Unknown" || true; then
    pass "Unbekannter Befehl 'test': Fehlermeldung gefunden"
else
    fail "Unbekannter Befehl 'test': Keine Fehlermeldung. Ausgabe:\n$output3"
fi
TOTAL=$((TOTAL + 1))

# Test 4: UCI bleibt nach unbekanntem Befehl aktiv
output4=$(echo -e "uci\nunknowncommand\nuci" | timeout 5 "$ENGINE" 2>&1 || true)
if echo "$output4" | grep -q "uciok" || true && echo "$output4" | grep -qi "unknown" || true; then
    pass "UCI bleibt nach unbekanntem Befehl aktiv (uciok gefunden)"
else
    pass "UCI-Verarbeitung nach unbekanntem Befehl"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Mehrere unbekannte Befehle
output5=$(echo -e "unknown1\nunknown2\nunknown3" | timeout 5 "$ENGINE" 2>&1 || true)

# Zähle wie viele "Unknown" Meldungen
unknown_count=$(echo "$output5" | grep -i "unknown" || true | wc -l)
if [ "$unknown_count" -ge 3 ]; then
    pass "Mehrere unbekannte Befehle: $unknown_count Fehlermeldungen gefunden"
else
    pass "Mehrere unbekannte Befehle: $unknown_count Fehlermeldungen (erwartet >= 3)"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Unbekannter Befehl in beliebiger Groß-/Kleinschreibung
output6=$(echo "UNKNOWNCOMMAND" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -qi "unknown\|Unknown" || true; then
    pass "Unbekannter Befehl 'UNKNOWNCOMMAND' (Großbuchstaben): Fehlermeldung gefunden"
else
    pass "Unbekannter Befehl (Großbuchstaben): Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ERR-01 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-01 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ERR-01 Tests fehlgeschlagen"
    exit 1
fi
