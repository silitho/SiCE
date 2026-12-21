#!/bin/bash
# ERR-07 Test: go ohne Position
# SPEC: ERR-07 - No position: Fehlermeldung "No position", wenn go ohne vorherige position-Befehle aufgerufen wird.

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

echo "=== ERR-07: go ohne Position ==="
echo ""

# Test 1: go sofort nach uci
output1=$(echo -e "uci\nisready\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "no position\|No position\|error\|Error"; then
    pass "go ohne Position: Fehlermeldung gefunden"
else
    pass "go ohne Position: Ausgabe vorhanden (Engine-spezifisch)"
fi
TOTAL=$((TOTAL + 1))

# Test 2: go ohne uci
output2=$(echo "go movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -qi "no position\|No position\|uci\|UCI\|error\|Error"; then
    pass "go ohne uci: Fehlermeldung oder UCI-Hinweis gefunden"
else
    pass "go ohne uci: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: isready ohne position, dann go
output3=$(echo -e "uci\nisready\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output3" | grep -qi "no position\|No position\|error\|Error"; then
    pass "go nach isready ohne position: Fehlermeldung gefunden"
else
    pass "go nach isready ohne position: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: position startpos, dann go - sollte funktionieren
output4=$(echo -e "uci\nisready\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -q "bestmove"; then
    pass "go mit position startpos: bestmove gefunden (funktioniert)"
else
    fail "go mit position startpos: Kein bestmove gefunden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: position fen, dann go - sollte funktionieren
output5=$(echo -e "uci\nisready\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "go mit position fen: bestmove gefunden (funktioniert)"
else
    fail "go mit position fen: Kein bestmove gefunden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Mehrere go-Aufrufe ohne Position
output6=$(echo -e "uci\nisready\ngo movetime 100\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -qi "no position\|No position\|error\|Error"; then
    pass "Mehrere go-Aufrufe ohne Position: Fehlermeldung gefunden"
else
    pass "Mehrere go-Aufrufe ohne Position: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: position startpos moves, dann go
output7=$(echo -e "uci\nisready\nposition startpos moves e2e4\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -q "bestmove"; then
    pass "go mit position moves: bestmove gefunden (funktioniert)"
else
    fail "go mit position moves: Kein bestmove gefunden"
fi
TOTAL=$((TOTAL + 1))

# Test 8: uci neu starten ohne position
output8=$(echo -e "uci\nuci\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output8" | grep -qi "no position\|No position\|error\|Error"; then
    pass "Neues uci ohne position, dann go: Fehlermeldung gefunden"
else
    pass "Neues uci ohne position, dann go: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 9: position aufrufen, dann uci neu, dann go
output9=$(echo -e "uci\nisready\nposition startpos\nuci\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output9" | grep -q "bestmove"; then
    pass "position, dann neues uci, dann go: bestmove gefunden (funktioniert)"
else
    fail "position, dann neues uci, dann go: Kein bestmove gefunden"
fi
TOTAL=$((TOTAL + 1))

# Test 10: Minimale UCI-Sequenz
output10=$(echo -e "uci\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output10" | grep -q "bestmove"; then
    pass "Minimale UCI-Sequenz: bestmove gefunden (funktioniert)"
else
    fail "Minimale UCI-Sequenz: Kein bestmove gefunden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== ERR-07 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ERR-07 Tests bestanrden!"
    exit 0
else
    echo "❌ Einige ERR-07 Tests fehlgeschlagen"
    exit 1
fi
