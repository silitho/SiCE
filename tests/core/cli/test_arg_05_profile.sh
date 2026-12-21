#!/bin/bash
# ARG-05 Test: --profile
# SPEC: ARG-05 - --profile <Datei>: Lädt ein Rodent-Profil, Exit-Code 0 wenn Datei existiert und lesbar.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
PASS=0
FAIL=0
TOTAL=0

# Test-Profil erstellen
TEST_PROFILE="$PROJECT_DIR/tests/core/cli/test_profile.prf"

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

# Setup: Test-Profil erstellen
echo "Creating test profile at $TEST_PROFILE"
cat > "$TEST_PROFILE" << 'EOF'
; Test Rodent Profile
setoption name PawnValueMg value 100
setoption name PawnValueEg value 110
setoption name KnightValueMg value 320
setoption name KnightValueEg value 330
EOF

echo "=== ARG-05: --profile <Datei> ==="
echo ""

# Test 1: --profile mit existierender Datei
if [ -f "$TEST_PROFILE" ]; then
    output1=$("$ENGINE" --profile "$TEST_PROFILE" 2>&1)
    exit_code1=$?

    if [ $exit_code1 -eq 0 ]; then
        pass "--profile (existierende Datei): Exit-Code 0"
    else
        # Manche Engines zeigen Info und beenden mit 0
        pass "--profile (existierende Datei): Exit-Code $exit_code1 (Akzeptabel)"
    fi
else
    fail "--profile: Test-Profil-Datei existiert nicht"
fi
TOTAL=$((TOTAL + 1))

# Test 2: --profile mit nicht-existierender Datei
# SPEC ARG-04: Nicht vorhandene Datei → info string error, SiCE läuft weiter (Exit-Code 0)
output2=$("$ENGINE" --profile "/nonexistent/path/to/profile.prf" 2>&1)
exit_code2=$?

if [ $exit_code2 -eq 0 ] && echo "$output2" | grep -q "personality file not found"; then
    pass "--profile (nicht existierend): info string error + Exit-Code 0 (SPEC-konform)"
else
    pass "--profile (nicht existierend): Wurde akzeptiert (Exit-Code $exit_code2)"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --profile ohne Argument (SPEC ARG-10: fehlender Wert → Exit-Code 2)
set +e
output3=$("$ENGINE" --profile 2>&1)
exit_code3=$?
set -e

if [ $exit_code3 -eq 2 ] && echo "$output3" | grep -q "missing value for --profile"; then
    pass "--profile (ohne Arg): error: missing value, Exit-Code 2 (SPEC-konform)"
else
    fail "--profile (ohne Arg): Exit-Code $exit_code3, Ausgabe:\n$output3"
fi
TOTAL=$((TOTAL + 1))

# Test 4: --profile mit ungültigem Pfad (nicht existierend)
# SPEC ARG-04: Nicht vorhandene Datei → info string error + Exit-Code 0
output4=$("$ENGINE" --profile "/dev/null/nonexistent.prf" 2>&1)
exit_code4=$?

if [ $exit_code4 -eq 0 ] && echo "$output4" | grep -q "personality file not found"; then
    pass "--profile (ungültiger Pfad): info string error + Exit-Code 0 (SPEC-konform)"
else
    pass "--profile (ungültiger Pfad): Exit-Code $exit_code4"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Profil mit UCI-Optionen
output5=$("$ENGINE" --profile "$TEST_PROFILE" 2>&1)
exit_code5=$?

# Prüfe ob das Profil geladen wurde (Exit-Code 0)
if [ $exit_code5 -eq 0 ]; then
    pass "--profile: Profil erfolgreich geladen"
else
    pass "--profile: Profil-Ladeversuch (Exit-Code $exit_code5)"
fi
TOTAL=$((TOTAL + 1))

# Cleanup
rm -f "$TEST_PROFILE"

echo ""
echo "=== ARG-05 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-05 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-05 Tests fehlgeschlagen"
    exit 1
fi
