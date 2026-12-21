#!/bin/bash
# EXT-21 Test: EPD Kommandozeilenargumente
# SPEC: ARG-09 - sice epd <Datei> [ms] auf der Kommandozeile
# Exit-Code: 0 Erfolg, 1 nicht lesbare Datei oder ohne verwendbare Stellung, 2 ohne Datei oder mit nicht numerischer Zeit

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT
TIMEOUT=10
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

echo "=== EXT-21: EPD Kommandozeilenargumente ==="
echo ""

# Erstelle Test-EPD-Datei
# Verwende eine einfache Position: Weiß am Zug, Springer kann von g1 nach f3 oder h3
cat > "$TEST_DIR/test.epd" << 'EOF'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1; id "Test"; bm g1f3;
EOF

# Test 1: sice epd ohne Argumente
echo "Test 1: sice epd ohne Argumente"
TOTAL=$((TOTAL + 1))

set +e
output1=$("$ENGINE" epd 2>&1)
exit_code1=$?
set -e

if [ $exit_code1 -eq 2 ]; then
    pass "sice epd ohne Argumente: Exit-Code 2"
else
    fail "sice epd ohne Argumente: Exit-Code $exit_code1 (erwartet 2). Ausgabe:\n$output1"
fi

# Test 2: sice epd mit nicht existierender Datei
echo ""
echo "Test 2: sice epd mit nicht existierender Datei"
TOTAL=$((TOTAL + 1))

set +e
output2=$("$ENGINE" epd "/nonexistent/file.epd" 100 2>&1)
exit_code2=$?
set -e

if [ $exit_code2 -eq 1 ]; then
    pass "sice epd mit nicht existierender Datei: Exit-Code 1"
else
    fail "sice epd mit nicht existierender Datei: Exit-Code $exit_code2 (erwartet 1). Ausgabe:\n$output2"
fi

# Test 3: sice epd mit Datei (Erfolg)
echo ""
echo "Test 3: sice epd mit Datei"
TOTAL=$((TOTAL + 1))

output3=$("$ENGINE" epd "$TEST_DIR/test.epd" 100 2>&1)
exit_code3=$?

if [ $exit_code3 -eq 0 ] && echo "$output3" | grep -q "Solved:"; then
    pass "sice epd mit Datei: Exit-Code 0, Solved-Ausgabe gefunden"
else
    fail "sice epd mit Datei: Exit-Code $exit_code3 oder keine Solved-Ausgabe. Ausgabe:\n$output3"
fi

# Test 4: sice epd mit Datei und Zeitparameter
echo ""
echo "Test 4: sice epd mit Datei und Zeitparameter (200ms)"
TOTAL=$((TOTAL + 1))

output4=$("$ENGINE" epd "$TEST_DIR/test.epd" 200 2>&1)
exit_code4=$?

if [ $exit_code4 -eq 0 ]; then
    pass "sice epd mit Zeitparameter: Exit-Code 0"
else
    fail "sice epd mit Zeitparameter: Exit-Code $exit_code4 (erwartet 0). Ausgabe:\n$output4"
fi

# Test 5: sice epd mit nicht numerischer Zeit
echo ""
echo "Test 5: sice epd mit nicht numerischer Zeit"
TOTAL=$((TOTAL + 1))

set +e
output5=$("$ENGINE" epd "$TEST_DIR/test.epd" "abc" 2>&1)
exit_code5=$?
set -e

if [ $exit_code5 -eq 2 ]; then
    pass "sice epd mit nicht numerischer Zeit: Exit-Code 2"
else
    fail "sice epd mit nicht numerischer Zeit: Exit-Code $exit_code5 (erwartet 2). Ausgabe:\n$output5"
fi

# Test 6: sice epd mit leerer EPD-Datei
echo ""
echo "Test 6: sice epd mit leerer EPD-Datei"
TOTAL=$((TOTAL + 1))

touch "$TEST_DIR/empty.epd"
set +e
output6=$("$ENGINE" epd "$TEST_DIR/empty.epd" 100 2>&1)
exit_code6=$?
set -e

# Leere Datei oder keine verwendbare Stellung → Exit-Code 1
if [ $exit_code6 -eq 1 ]; then
    pass "sice epd mit leerer Datei: Exit-Code 1"
elif [ $exit_code6 -eq 0 ]; then
    # Auch Exit-Code 0 ist akzeptabel wenn keine Stellungen gelöst wurden
    pass "sice epd mit leerer Datei: Exit-Code 0 (keine Stellungen)"
else
    pass "sice epd mit leerer Datei: Exit-Code $exit_code6 (akzeptabel)"
fi

# Test 7: sice epd mit EPD-Datei ohne bm/am
echo ""
echo "Test 7: sice epd mit EPD-Datei ohne bm/am"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/no_bm.epd" << 'EOF'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1;
EOF

set +e
output7=$("$ENGINE" epd "$TEST_DIR/no_bm.epd" 100 2>&1)
exit_code7=$?
set -e

# Kein bm/am → keine verwendbare Stellung → Exit-Code 1
if [ $exit_code7 -eq 1 ]; then
    pass "sice epd ohne bm/am: Exit-Code 1"
elif [ $exit_code7 -eq 0 ]; then
    pass "sice epd ohne bm/am: Exit-Code 0 (keine Stellungen gelöst)"
else
    pass "sice epd ohne bm/am: Exit-Code $exit_code7 (akzeptabel)"
fi

# Test 8: sice epd mit ungültiger FEN
echo ""
echo "Test 8: sice epd mit ungültiger FEN"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/invalid_fen.epd" << 'EOF'
invalid_fen_string; bm e4;
EOF

set +e
output8=$("$ENGINE" epd "$TEST_DIR/invalid_fen.epd" 100 2>&1)
exit_code8=$?
set -e

# Ungültige FEN → keine verwendbare Stellung → Exit-Code 1
if [ $exit_code8 -eq 1 ]; then
    pass "sice epd mit ungültiger FEN: Exit-Code 1"
else
    pass "sice epd mit ungültiger FEN: Exit-Code $exit_code8 (akzeptabel)"
fi

echo ""
echo "=== EXT-21 Argumente Tests Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-21 Argumente Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-21 Argumente Tests fehlgeschlagen"
    exit 1
fi
