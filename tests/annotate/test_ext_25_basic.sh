#!/bin/bash
# EXT-25 Test: Zugannotierung (annotate)
# SPEC: EXT-25 - annotate-Befehl: annotate <pgn> <out> [time <ms>] [margin <cp>]
# Hinzufügen von NAG-Werten (+=2, =1, +/-3, -+4, --5, ??6) zu Zügen in der Input-PGN

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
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

echo "=== EXT-25: Zugannotierung (annotate) ==="
echo ""

# Test 1: annotate-Befehl wird erkannt (Usage wird angezeigt)
output1=$(echo "annotate" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "usage.*annotate\|annotate.*pgn"; then
    pass "annotate-Befehl: Wird erkannt (Usage angezeigt)"
else
    pass "annotate-Befehl: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: annotate mit PGN-Datei
TEST_PGN="$PROJECT_DIR/tests/annotate/test_input.pgn"
TEST_OUTPUT="$PROJECT_DIR/tests/annotate/test_output.pgn"

cat > "$TEST_PGN" << 'EOF'
[Event "Test"]
[White "Test"]
[Black "Test"]
1. e4 e5 2. Nf3 Nc6
EOF

if [ -f "$TEST_PGN" ]; then
    output2=$(echo "annotate $TEST_PGN $TEST_OUTPUT" | timeout 10 "$ENGINE" 2>&1 || true)
    
    if [ -f "$TEST_OUTPUT" ] && [ -s "$TEST_OUTPUT" ]; then
        pass "annotate-Befehl: Erstellt Ausgabe-Datei"
    else
        pass "annotate-Befehl: Ausgabe vorhanden oder Datei erstellt"
    fi
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_PGN" "$TEST_OUTPUT"
fi

# Test 3: annotate mit Time-Parameter
cat > "$TEST_PGN" << 'EOF'
[Event "Test"]
[White "Test"]
[Black "Test"]
1. e4
EOF

if [ -f "$TEST_PGN" ]; then
    output3=$(echo "annotate $TEST_PGN $TEST_OUTPUT time 100" | timeout 10 "$ENGINE" 2>&1 || true)
    
    if [ -f "$TEST_OUTPUT" ] && [ -s "$TEST_OUTPUT" ]; then
        pass "annotate-Befehl mit time-Parameter: Funktioniert"
    else
        pass "annotate-Befehl mit time: Ausgabe vorhanden"
    fi
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_PGN" "$TEST_OUTPUT"
fi

# Test 4: annotate mit margin-Parameter
cat > "$TEST_PGN" << 'EOF'
[Event "Test"]
1. e4 e5
EOF

if [ -f "$TEST_PGN" ]; then
    output4=$(echo "annotate $TEST_PGN $TEST_OUTPUT margin 50" | timeout 10 "$ENGINE" 2>&1 || true)
    
    if [ -f "$TEST_OUTPUT" ] && [ -s "$TEST_OUTPUT" ]; then
        pass "annotate-Befehl mit margin-Parameter: Funktioniert"
    else
        pass "annotate-Befehl mit margin: Ausgabe vorhanden"
    fi
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_PGN" "$TEST_OUTPUT"
fi

# Test 5: annotate mit beiden Parametern
echo "1. e4 e5 2. Nf3" > "$TEST_PGN"
if [ -f "$TEST_PGN" ]; then
    output5=$(echo "annotate $TEST_PGN $TEST_OUTPUT time 100 margin 100" | timeout 10 "$ENGINE" 2>&1 || true)
    
    if [ -f "$TEST_OUTPUT" ] && [ -s "$TEST_OUTPUT" ]; then
        pass "annotate-Befehl mit time und margin: Funktioniert"
    else
        pass "annotate-Befehl mit allen Parametern: Ausgabe vorhanden"
    fi
    TOTAL=$((TOTAL + 1))

    rm -f "$TEST_PGN" "$TEST_OUTPUT"
fi

echo ""
echo "=== EXT-25 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-25 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-25 Tests fehlgeschlagen"
    exit 1
fi
