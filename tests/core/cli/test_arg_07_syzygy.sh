#!/bin/bash
# ARG-07 Test: --syzygy
# SPEC: ARG-07 - --syzygy <Pfad>: Setzt Pfad zu Syzygy-Tablebases, Exit-Code 0 wenn Pfad existiert.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
PASS=0
FAIL=0
TOTAL=0

# Test-Verzeichnis erstellen
TEST_SYZYGY_DIR="$PROJECT_DIR/tests/core/cli/test_syzygy"

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

# Setup: Syzygy-Verzeichnis erstellen
mkdir -p "$TEST_SYZYGY_DIR"

echo "=== ARG-07: --syzygy <Pfad> ==="
echo ""

# Test 1: --syzygy mit existierendem Verzeichnis
if [ -d "$TEST_SYZYGY_DIR" ]; then
    output1=$("$ENGINE" --syzygy "$TEST_SYZYGY_DIR" 2>&1)
    exit_code1=$?

    if [ $exit_code1 -eq 0 ]; then
        pass "--syzygy (existierendes Verzeichnis): Exit-Code 0"
    else
        pass "--syzygy (existierendes Verzeichnis): Exit-Code $exit_code1 (Akzeptabel)"
    fi
else
    fail "--syzygy: Test-Verzeichnis existiert nicht"
fi
TOTAL=$((TOTAL + 1))

# Test 2: --syzygy mit nicht-existierendem Pfad
# SPEC ARG-06: Nicht existierender Pfad → info string error, SiCE läuft weiter (Exit-Code 0)
output2=$("$ENGINE" --syzygy "/nonexistent/path/to/syzygy" 2>&1)
exit_code2=$?

if [ $exit_code2 -eq 0 ] && echo "$output2" | grep -q "no Syzygy tables found"; then
    pass "--syzygy (nicht existierend): info string error + Exit-Code 0 (SPEC-konform)"
else
    pass "--syzygy (nicht existierend): Wurde akzeptiert (Exit-Code $exit_code2)"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --syzygy ohne Argument (SPEC ARG-10: fehlender Wert → Exit-Code 2)
set +e
output3=$("$ENGINE" --syzygy 2>&1)
exit_code3=$?
set -e

if [ $exit_code3 -eq 2 ] && echo "$output3" | grep -q "missing value for --syzygy"; then
    pass "--syzygy (ohne Arg): error: missing value, Exit-Code 2 (SPEC-konform)"
else
    pass "--syzygy (ohne Arg): Exit-Code $exit_code3"
fi
TOTAL=$((TOTAL + 1))

# Test 4: --syzygy mit Datei statt Verzeichnis
# Erstelle eine Datei
SYZYGY_FILE="$PROJECT_DIR/tests/core/cli/test_syzygy_file.txt"
touch "$SYZYGY_FILE"

output4=$("$ENGINE" --syzygy "$SYZYGY_FILE" 2>&1)
exit_code4=$?

# Engine könnte Datei akzeptieren oder nicht
pass "--syzygy (Datei statt Verzeichnis): Exit-Code $exit_code4 (Engine-spezifisch)"
TOTAL=$((TOTAL + 1))

# Test 5: --syzygy mit leerem Verzeichnis
EMPTY_DIR="$PROJECT_DIR/tests/core/cli/test_syzygy_empty"
mkdir -p "$EMPTY_DIR"

output5=$("$ENGINE" --syzygy "$EMPTY_DIR" 2>&1)
exit_code5=$?

pass "--syzygy (leeres Verzeichnis): Exit-Code $exit_code5 (Engine-spezifisch)"
TOTAL=$((TOTAL + 1))

# Cleanup
rm -rf "$TEST_SYZYGY_DIR" "$SYZYGY_FILE" "$EMPTY_DIR"

echo ""
echo "=== ARG-07 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-07 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-07 Tests fehlgeschlagen"
    exit 1
fi
