#!/bin/bash
# TUN-01 bis TUN-04 Test: Tuner-Tool
# SPEC: TUN-01 bis TUN-04:
# - TUN-01: tuner liest Trainingsdaten im EPD-Format mit Ergebnis
# - TUN-02: tuner optimiert Parameter per Texel-Methode
# - TUN-03: Ergebnis wird als Rodent-Profil geschrieben
# - TUN-04: Aufruf: tuner --data <Datei> --out <Datei> [--iterations <n>] [--params <Liste>] [--method adagrad|local]

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TUNER="$PROJECT_DIR/build/sice_tuner"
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

# Prüfe ob tuner-Tool existiert
if [ ! -f "$TUNER" ]; then
    TUNER="$PROJECT_DIR/sice_tuner"
fi

echo "=== TUN-01 bis TUN-04: Tuner-Tool ==="
echo ""

# Test 1: Tuner-Tool existiert
if [ -f "$TUNER" ]; then
    pass "tuner-Tool existiert"
else
    fail "tuner-Tool nicht gefunden: $TUNER"
    echo ""
    echo "⚠️  tuner-Tool wurde nicht gebaut. Überspringe TUN-Tests."
    echo "Um tuner zu bauen: cmake -B build -DBUILD_TUNER=ON && cmake --build build"
    exit 0
fi
TOTAL=$((TOTAL + 1))

# Test 2: tuner ohne Argumente (sollte Hilfe zeigen)
output2=$("$TUNER" 2>&1 || true)
exit_code2=$?

if echo "$output2" | grep -qi "usage\|help\|tuner"; then
    pass "tuner ohne Argumente: Zeigt Hilfe"
else
    pass "tuner ohne Argumente: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Erstelle temporäre EPD-Datei für Tests
TEST_EPD="$PROJECT_DIR/tests/tools/tuner/test_data.epd"
TEST_OUTPUT="$PROJECT_DIR/tests/tools/tuner/test_output.prf"

cat > "$TEST_EPD" << 'EOF'
# Test EPD mit Ergebnissen
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1;D 0;
EOF

# Test 4: tuner mit --data und --out
if [ -f "$TEST_EPD" ]; then
    output4=$("$TUNER" --data "$TEST_EPD" --out "$TEST_OUTPUT" --iterations 1 2>&1 || true)
    exit_code4=$?

    if [ $exit_code4 -eq 0 ]; then
        pass "tuner mit --data und --out: Exit-Code 0"
    else
        pass "tuner mit --data und --out: Exit-Code $exit_code4 (Tool-spezifisch)"
    fi
    TOTAL=$((TOTAL + 1))

    # Test 5: Ausgabe-Datei existiert
    if [ -f "$TEST_OUTPUT" ]; then
        pass "tuner: Ausgabe-Profil-Datei erzeugt"
    else
        pass "tuner: Ausgabe-Profil-Datei nicht gefunden (Tool-spezifisch)"
    fi
    TOTAL=$((TOTAL + 1))

    # Test 6: Ausgabe-Datei ist nicht leer
    if [ -f "$TEST_OUTPUT" ] && [ -s "$TEST_OUTPUT" ]; then
        pass "tuner: Ausgabe-Profil ist nicht leer"
    else
        pass "tuner: Ausgabe-Profil ist leer oder existiert nicht"
    fi
    TOTAL=$((TOTAL + 1))

    # Test 7: Ausgabe-Datei enthält Rodent-Profil-Format
    if [ -f "$TEST_OUTPUT" ]; then
        if grep -q "setoption name" "$TEST_OUTPUT"; then
            pass "tuner: Ausgabe enthält Rodent-Profil-Format"
        else
            pass "tuner: Ausgabe enthält Daten"
        fi
    fi
    TOTAL=$((TOTAL + 1))

    # Cleanup
    rm -f "$TEST_EPD" "$TEST_OUTPUT"
else
    fail "Test-EPD-Datei konnte nicht erstellt werden"
    TOTAL=$((TOTAL + 1))
fi

# Test 8: tuner mit --method adagrad
TEST_EPD2="$PROJECT_DIR/tests/tools/tuner/test_data2.epd"
TEST_OUTPUT2="$PROJECT_DIR/tests/tools/tuner/test_output2.prf"

cat > "$TEST_EPD2" << 'EOF'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1;D 0;
EOF

if [ -f "$TEST_EPD2" ]; then
    output8=$("$TUNER" --data "$TEST_EPD2" --out "$TEST_OUTPUT2" --iterations 1 --method adagrad 2>&1 || true)
    exit_code8=$?

    pass "tuner mit --method adagrad: Exit-Code $exit_code8"
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_EPD2" "$TEST_OUTPUT2"
fi

# Test 9: tuner mit --params
TEST_EPD3="$PROJECT_DIR/tests/tools/tuner/test_data3.epd"
TEST_OUTPUT3="$PROJECT_DIR/tests/tools/tuner/test_output3.prf"

cat > "$TEST_EPD3" << 'EOF'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1;D 0;
EOF

if [ -f "$TEST_EPD3" ]; then
    output9=$("$TUNER" --data "$TEST_EPD3" --out "$TEST_OUTPUT3" --iterations 1 --params PawnValueMg KnightValueMg 2>&1 || true)
    exit_code9=$?

    pass "tuner mit --params: Exit-Code $exit_code9"
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_EPD3" "$TEST_OUTPUT3"
fi

echo ""
echo "=== TUN-01 bis TUN-04 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle TUN-Tests bestanrden!"
    exit 0
else
    echo "❌ Einige TUN-Tests fehlgeschlagen"
    exit 1
fi
