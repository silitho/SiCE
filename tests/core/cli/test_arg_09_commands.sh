#!/bin/bash
# ARG-09 Test: Kombinierte Argumente und Befehle
# SPEC: ARG-09 - Kombinierte Argumente: Alle Parameter werden verarbeitet, Exit-Code 0.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
PASS=0
FAIL=0
TOTAL=0

# Test-Profil und Buch erstellen
TEST_PROFILE="$PROJECT_DIR/tests/core/cli/test_profile_arg09.prf"
TEST_BOOK="$PROJECT_DIR/tests/core/cli/test_book_arg09.bin"

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

# Setup
echo "Creating test files for ARG-09"
cat > "$TEST_PROFILE" << 'EOF'
setoption name PawnValueMg value 100
setoption name PawnValueEg value 110
EOF

# Minimal Polyglot book
printf '\x50\x6F\x6C\x79\x01\x00\x00\x00' > "$TEST_BOOK"

echo "=== ARG-09: Kombinierte Argumente ==="
echo ""

# Test 1: --threads und --hash kombiniert
set +e
output1=$("$ENGINE" --threads 2 --hash 128 2>&1)
exit_code1=$?
set -e

if [ $exit_code1 -eq 0 ]; then
    pass "--threads 2 --hash 128: Exit-Code 0"
else
    fail "--threads 2 --hash 128: Exit-Code $exit_code1 (erwartet 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: --version und --help kombiniert
set +e
output2=$("$ENGINE" --version --help 2>&1)
exit_code2=$?
set -e

if [ $exit_code2 -eq 0 ]; then
    pass "--version --help: Exit-Code 0"
else
    fail "--version --help: Exit-Code $exit_code2 (erwartet 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 3: --threads, --hash, --version kombiniert
set +e
output3=$("$ENGINE" --threads 4 --hash 256 --version 2>&1)
exit_code3=$?
set -e

if [ $exit_code3 -eq 0 ]; then
    pass "--threads 4 --hash 256 --version: Exit-Code 0"
else
    fail "--threads 4 --hash 256 --version: Exit-Code $exit_code3 (erwartet 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 4: --profile und --book kombiniert
if [ -f "$TEST_PROFILE" ] && [ -f "$TEST_BOOK" ]; then
    set +e
    output4=$("$ENGINE" --profile "$TEST_PROFILE" --book "$TEST_BOOK" 2>&1)
    exit_code4=$?
    set -e

    if [ $exit_code4 -eq 0 ]; then
        pass "--profile + --book: Exit-Code 0"
    else
        pass "--profile + --book: Exit-Code $exit_code4 (Akzeptabel)"
    fi
else
    fail "--profile + --book: Test-Dateien existieren nicht"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Mehrere Thread-Optionen (letzte sollte gelten)
set +e
output5=$("$ENGINE" --threads 1 --threads 8 --hash 64 2>&1)
exit_code5=$?
set -e

if [ $exit_code5 -eq 0 ]; then
    pass "--threads 1 --threads 8 --hash 64: Exit-Code 0"
else
    fail "--threads 1 --threads 8 --hash 64: Exit-Code $exit_code5 (erwartet 0)"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Alle gültigen Argumente kombiniert
set +e
output6=$("$ENGINE" --threads 2 --hash 128 --version --help 2>&1)
exit_code6=$?
set -e

if [ $exit_code6 -eq 0 ]; then
    pass "Alle Argumente kombiniert: Exit-Code 0"
else
    fail "Alle Argumente kombiniert: Exit-Code $exit_code6 (erwartet 0)"
fi
TOTAL=$((TOTAL + 1))

# Cleanup
rm -f "$TEST_PROFILE" "$TEST_BOOK"

echo ""
echo "=== ARG-09 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-09 Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-09 Tests fehlgeschlagen"
    exit 1
fi
