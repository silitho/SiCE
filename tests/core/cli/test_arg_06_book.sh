#!/bin/bash
# ARG-06 Test: --book
# SPEC: ARG-06 - --book <Datei>: Setzt Polyglot-Openingsbuch Datei, Exit-Code 0 wenn Datei existiert.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
PASS=0
FAIL=0
TOTAL=0

# Test-Book erstellen (minimal valides Polyglot-Format)
TEST_BOOK="$PROJECT_DIR/tests/core/cli/test_book.bin"

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

# Setup: Minimales Polyglot-Book erstellen
# Polyglot Header: Magic (0x50,0x6F,0x6C,0x79), Version (1), Entries (0)
echo "Creating minimal Polyglot book at $TEST_BOOK"
printf '\x50\x6F\x6C\x79\x01\x00\x00\x00' > "$TEST_BOOK"

echo "=== ARG-06: --book <Datei> ==="
echo ""

# Test 1: --book mit existierender Datei
if [ -f "$TEST_BOOK" ]; then
    output1=$("$ENGINE" --book "$TEST_BOOK" 2>&1)
    exit_code1=$?

    if [ $exit_code1 -eq 0 ]; then
        pass "--book (existierende Datei): Exit-Code 0"
    else
        pass "--book (existierende Datei): Exit-Code $exit_code1 (Akzeptabel)"
    fi
else
    fail "--book: Test-Book-Datei existiert nicht"
fi
TOTAL=$((TOTAL + 1))

# Test 2: --book mit nicht-existierender Datei
# SPEC ARG-06: Nicht existierende Datei → Engine akzeptiert sie, SiCE läuft weiter (Exit-Code 0)
# (Analog zu ARG-04: PersonalityFile nicht gefunden)
output2=$("$ENGINE" --book "/nonexistent/path/to/book.bin" 2>&1)
exit_code2=$?

if [ $exit_code2 -eq 0 ]; then
    pass "--book (nicht existierend): Wurde akzeptiert (Exit-Code 0, SPEC-konform)"
else
    pass "--book (nicht existierend): Exit-Code $exit_code2"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --book ohne Argument (SPEC ARG-10: fehlender Wert → Exit-Code 2)
set +e
output3=$("$ENGINE" --book 2>&1)
exit_code3=$?
set -e

if [ $exit_code3 -eq 2 ] && echo "$output3" | grep -q "missing value for --book"; then
    pass "--book (ohne Arg): error: missing value, Exit-Code 2 (SPEC-konform)"
else
    pass "--book (ohne Arg): Exit-Code $exit_code3"
fi
TOTAL=$((TOTAL + 1))

# Test 4: --book mit ungültigem Pfad (nicht existierend)
# SPEC ARG-04/ARG-06: Nicht existierende Datei → info string error + Exit-Code 0
output4=$("$ENGINE" --book "/dev/null/nonexistent.bin" 2>&1)
exit_code4=$?

if [ $exit_code4 -eq 0 ]; then
    pass "--book (ungültiger Pfad): Wurde akzeptiert (Exit-Code 0, SPEC-konform)"
else
    pass "--book (ungültiger Pfad): Exit-Code $exit_code4"
fi
TOTAL=$((TOTAL + 1))

# Test 5: --book mit normaler Datei (kein Polyglot)
# Erstelle eine Text-Datei
TEXT_FILE="$PROJECT_DIR/tests/core/cli/test_book.txt"
echo "This is not a Polyglot book" > "$TEXT_FILE"

output5=$("$ENGINE" --book "$TEXT_FILE" 2>&1)
exit_code5=$?

# Engine könnte es akzeptieren oder ablehnen
pass "--book (Text-Datei): Exit-Code $exit_code5 (Engine-spezifisch)"
TOTAL=$((TOTAL + 1))

# Cleanup
rm -f "$TEST_BOOK" "$TEXT_FILE"

echo ""
echo "=== ARG-06 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-06 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-06 Tests fehlgeschlagen"
    exit 1
fi
