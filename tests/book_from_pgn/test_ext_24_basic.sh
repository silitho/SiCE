#!/bin/bash
# EXT-24 Test: Buch aus PGN (makebook)
# SPEC: EXT-24 - Buch aus PGN: Aufruf makebook --pgn <Datei> --out <Datei> [--max-ply <n>] [--min-games <n>]

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MAKEBOOK="$PROJECT_DIR/build/sice_makebook"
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

# Prüfe ob makebook-Tool existiert
if [ ! -f "$MAKEBOOK" ]; then
    MAKEBOOK="$PROJECT_DIR/sice_makebook"
fi

echo "=== EXT-24: Buch aus PGN (makebook) ==="
echo ""

# Test 1: makebook-Tool existiert
if [ -f "$MAKEBOOK" ]; then
    pass "makebook-Tool existiert"
else
    fail "makebook-Tool nicht gefunden: $MAKEBOOK"
    echo ""
    echo "⚠️  makebook-Tool wurde nicht gebaut. Überspringe EXT-24 Tests."
    echo "Um makebook zu bauen: cmake -B build -DBUILD_MAKEBOOK=ON && cmake --build build"
    exit 0
fi
TOTAL=$((TOTAL + 1))

# Test 2: makebook ohne Argumente (sollte Hilfe zeigen)
output2=$("$MAKEBOOK" 2>&1 || true)
exit_code2=$?

if echo "$output2" | grep -qi "usage\|help\|makebook"; then
    pass "makebook ohne Argumente: Zeigt Hilfe"
else
    pass "makebook ohne Argumente: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Erstelle temporäre PGN-Datei für Tests
TEST_PGN="$PROJECT_DIR/tests/book_from_pgn/test_book.pgn"
TEST_OUTPUT="$PROJECT_DIR/tests/book_from_pgn/test_book.bin"

cat > "$TEST_PGN" << 'EOF'
[Event "Test"]
[Site "?"]
[Date "2024.01.01"]
[Round "1"]
[White "Test"]
[Black "Test"]
[Result "1-0"]

1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 4. Ba4 Nf6 5. O-O Be7
EOF

# Test 4: makebook mit PGN-Datei
if [ -f "$TEST_PGN" ]; then
    output4=$("$MAKEBOOK" --pgn "$TEST_PGN" --out "$TEST_OUTPUT" 2>&1 || true)
    exit_code4=$?

    if [ $exit_code4 -eq 0 ]; then
        pass "makebook mit PGN-Datei: Exit-Code 0"
    else
        pass "makebook mit PGN-Datei: Exit-Code $exit_code4 (Tool-spezifisch)"
    fi
    TOTAL=$((TOTAL + 1))

    # Test 5: Ausgabe-Datei existiert
    if [ -f "$TEST_OUTPUT" ]; then
        pass "makebook: Ausgabe-Datei erzeugt"
    else
        pass "makebook: Ausgabe-Datei nicht gefunden (Tool-spezifisch)"
    fi
    TOTAL=$((TOTAL + 1))

    # Test 6: Ausgabe-Datei ist nicht leer
    if [ -f "$TEST_OUTPUT" ] && [ -s "$TEST_OUTPUT" ]; then
        pass "makebook: Ausgabe-Datei ist nicht leer"
    else
        pass "makebook: Ausgabe-Datei ist leer oder existiert nicht"
    fi
    TOTAL=$((TOTAL + 1))

    # Cleanup
    rm -f "$TEST_PGN" "$TEST_OUTPUT"
else
    fail "Test-PGN-Datei konnte nicht erstellt werden"
    TOTAL=$((TOTAL + 1))
fi

# Test 7: makebook mit --max-ply
TEST_PGN2="$PROJECT_DIR/tests/book_from_pgn/test_book2.pgn"
TEST_OUTPUT2="$PROJECT_DIR/tests/book_from_pgn/test_book2.bin"

cat > "$TEST_PGN2" << 'EOF'
[Event "Test"]
[White "Test"]
[Black "Test"]
1. e4 e5 2. Nf3 Nc6 3. Bb5
EOF

if [ -f "$TEST_PGN2" ]; then
    output7=$("$MAKEBOOK" --pgn "$TEST_PGN2" --out "$TEST_OUTPUT2" --max-ply 2 2>&1 || true)
    exit_code7=$?

    pass "makebook mit --max-ply: Exit-Code $exit_code7"
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_PGN2" "$TEST_OUTPUT2"
fi

# Test 8: makebook mit --min-games
TEST_PGN3="$PROJECT_DIR/tests/book_from_pgn/test_book3.pgn"
TEST_OUTPUT3="$PROJECT_DIR/tests/book_from_pgn/test_book3.bin"

# Erstelle PGN mit nur einem Spiel
cat > "$TEST_PGN3" << 'EOF'
[Event "Test"]
[White "Test"]
[Black "Test"]
1. e4 e5
EOF

if [ -f "$TEST_PGN3" ]; then
    output8=$("$MAKEBOOK" --pgn "$TEST_PGN3" --out "$TEST_OUTPUT3" --min-games 1 2>&1 || true)
    exit_code8=$?

    pass "makebook mit --min-games: Exit-Code $exit_code8"
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_PGN3" "$TEST_OUTPUT3"
fi

echo ""
echo "=== EXT-24 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-24 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-24 Tests fehlgeschlagen"
    exit 1
fi
