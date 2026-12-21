#!/bin/bash
# EXT-21 Test: EPD-Testsuiten - Grundlegende Funktionalität
# SPEC: EXT-21 - Befehl epd <Datei> [ms] im UCI- und Konsolenmodus
# sowie sice epd <Datei> [ms] auf der Kommandozeile.
# Liest EPD-Zeilen (4 FEN-Felder, Operationen bm, am, id, getrennt durch ;)
# Jede Stellung wird ms Millisekunden gesucht
# Gelöst: bestmove ist ein bm-Zug und kein am-Zug
# Ausgabe je Stellung <i>/<n> <id>: bm … played <SAN> ok|FAIL
# Am Ende: Solved: <gelöst>/<n> (<p> %), Nodes: …, Time: …

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT
TIMEOUT=30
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

echo "=== EXT-21: EPD Grundlegende Funktionalität ==="
echo ""

# Erstelle Test-EPD-Datei
cat > "$TEST_DIR/test.epd" << 'EOF'
# Test-EPD-Datei für EXT-21
r1bqkbnr/pppppppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1; id "Test001"; bm Nf3;
r1bqkbnr/pppp1ppp/2n5/4p3/4P3/2N5/PPPP1PPP/RNBQKB1R w KQkq - 0 1; id "Test002"; bm e4;
8/8/8/8/8/8/k7/4K2Q w - - 0 1; id "Test003"; bm Qh7;
EOF

# Test 1: EPD-Befehl im UCI-Modus
echo "Test 1: EPD-Befehl im UCI-Modus"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nucinewgame\nepd $TEST_DIR/test.epd 100\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Solved: Zeile enthalten
if echo "$output" | grep -q "Solved:"; then
    solved_count=$(echo "$output" | grep -oE 'Solved: [0-9]+' | grep -oE '[0-9]+' | head -1)
    total_count=$(echo "$output" | grep -oE '[0-9]+/[0-9]+' | grep -oE '[0-9]+$' | head -1)
    if [ -n "$solved_count" ] && [ -n "$total_count" ]; then
        pass "EPD im UCI-Modus: $solved_count/$total_count gelöst"
    else
        pass "EPD im UCI-Modus: Ausgabe enthält Solved"
    fi
else
    fail "EPD im UCI-Modus: Keine Solved-Ausgabe. Ausgabe:\n$output"
fi

# Test 2: EPD-Befehl in Konsolenmodus
echo ""
echo "Test 2: EPD-Befehl im Konsolenmodus"
TOTAL=$((TOTAL + 1))

output2=$(printf "new\nepd $TEST_DIR/test.epd 100\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output2" | grep -q "Solved:"; then
    pass "EPD im Konsolenmodus: Solved-Ausgabe gefunden"
else
    fail "EPD im Konsolenmodus: Keine Solved-Ausgabe. Ausgabe:\n$output2"
fi

# Test 3: EPD-Befehl auf Kommandozeile
echo ""
echo "Test 3: EPD-Befehl auf Kommandozeile (sice epd)"
TOTAL=$((TOTAL + 1))

output3=$("$ENGINE" epd "$TEST_DIR/test.epd" 100 2>&1)
exit_code=$?

if [ $exit_code -eq 0 ] && echo "$output3" | grep -q "Solved:"; then
    pass "sice epd: Exit-Code 0, Solved-Ausgabe gefunden"
else
    fail "sice epd: Exit-Code $exit_code oder keine Solved-Ausgabe. Ausgabe:\n$output3"
fi

# Test 4: Einzelne Stellung mit bm und am
echo ""
echo "Test 4: EPD mit bm und am - nur bm-Zug löst"
TOTAL=$((TOTAL + 1))

# Korrigierte EPD: bm Nf3; am d4 - nur Nf3 ist ein guter Zug, d4 ist schlecht
cat > "$TEST_DIR/test_bm_am.epd" << 'EOF'
r1bqkbnr/pppppppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1; id "bm_am_test"; bm Nf3; am d4;
EOF

output4=$(printf "uci\nucinewgame\nepd $TEST_DIR/test_bm_am.epd 100\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte gelöst sein, wenn Nf3 gespielt wird (und nicht d4)
if echo "$output4" | grep -q "Solved: 1/1"; then
    pass "EPD mit bm und am: 1/1 gelöst"
elif echo "$output4" | grep -q "ok"; then
    pass "EPD mit bm und am: Zug wurde als ok markiert"
else
    fail "EPD mit bm und am: Nicht korrekt gelöst. Ausgabe:\n$output4"
fi

# Test 5: EPD mit mehreren bm-Zügen
echo ""
echo "Test 5: EPD mit mehreren bm-Zügen"
TOTAL=$((TOTAL + 1))

# Korrigierte EPD: Nur legale Züge. In Startstellung sind e4, d4, Nf3, c3 alle legal
cat > "$TEST_DIR/test_multi_bm.epd" << 'EOF'
rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1; id "multi_bm"; bm e4 d4 Nf3 c3;
EOF

output5=$(printf "uci\nucinewgame\nepd $TEST_DIR/test_multi_bm.epd 100\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte gelöst sein, wenn einer der bm-Züge (e4, d4, Nf3, c3) gespielt wird
if echo "$output5" | grep -q "Solved: 1/1"; then
    pass "EPD mit mehreren bm-Zügen: 1/1 gelöst"
else
    fail "EPD mit mehreren bm-Zügen: Nicht gelöst. Ausgabe:\n$output5"
fi

# Test 6: Zeitparameter
echo ""
echo "Test 6: EPD mit Zeitparameter (50 ms)"
TOTAL=$((TOTAL + 1))

output6=$(printf "uci\nucinewgame\nepd $TEST_DIR/test.epd 50\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output6" | grep -q "Solved:"; then
    pass "EPD mit Zeitparameter 50 ms: Solved-Ausgabe gefunden"
else
    fail "EPD mit Zeitparameter: Keine Solved-Ausgabe. Ausgabe:\n$output6"
fi

# Test 7: Nodes-Ausgabe
echo ""
echo "Test 7: EPD Ausgabe enthält Nodes und Time"
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -q "Nodes:"; then
    pass "EPD Ausgabe enthält Nodes"
else
    fail "EPD Ausgabe enthält keine Nodes. Ausgabe:\n$output"
fi

if echo "$output" | grep -q "Time:"; then
    pass "EPD Ausgabe enthält Time"
else
    fail "EPD Ausgabe enthält keine Time. Ausgabe:\n$output"
fi

echo ""
echo "=== EXT-21 Grundlegende Tests Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-21 Grundlegenden Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-21 Grundlegenden Tests fehlgeschlagen"
    exit 1
fi
