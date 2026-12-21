#!/bin/bash
# SiCE - Undefined Behavior Detection mit Valgrind
# Testet auf Undefined Behavior (CWE-754, CWE-476)
# Tool: Valgrind --tool=memcheck
# CERT: EXP30-C, EXP33-C, EXP34-C

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common.sh"
TIMEOUT=120

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

PASSED=0
FAILED=0
TOTAL=0

# Run the engine under Valgrind. A timeout or crash must never count as "no leak found".
VG_BROKEN=""
vg() {
    timeout "$TIMEOUT" valgrind "$@"
    local rc=$?
    VG_BROKEN=""
    if [ $rc -ne 0 ] && [ $rc -ne 1 ]; then VG_BROKEN="Exit-Code $rc (124 = Zeitüberschreitung)"; fi
    return $rc
}

pass() {
    if [ -n "$VG_BROKEN" ]; then
        fail "$1" "Lauf nicht verwertbar: $VG_BROKEN"
        VG_BROKEN=""
        return
    fi
    PASSED=$((PASSED + 1))
    TOTAL=$((TOTAL + 1))
    echo -e "${GREEN}✅ PASS${NC}: $1"
}

fail() {
    FAILED=$((FAILED + 1))
    TOTAL=$((TOTAL + 1))
    echo -e "${RED}❌ FAIL${NC}: $1"
    echo "   Details: $2"
}

log() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

echo "=========================================="
echo "SiCE - Undefined Behavior Tests (CWE-754)"
echo "=========================================="
echo ""

# Prüfe ob Valgrind installiert ist
if ! command -v valgrind &> /dev/null; then
    echo "Valgrind ist nicht installiert."
    exit $SKIP_CODE
fi

# Prüfe ob Engine existiert
if [ ! -f "$ENGINE" ]; then
    echo "Engine nicht gefunden: $ENGINE"
    exit 1
fi

echo "Testing for undefined behavior with Valgrind..."
echo ""

# Test 1: Invalid reads/writes
echo ""
log "Test 1: Keine Invalid Reads/Writes"

VALGRIND_LOG=$(mktemp)
vg --tool=memcheck --leak-check=summary --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nposition startpos\ngo depth 10\nquit' 2>&1

# Prüfe auf Invalid reads/writes
if grep -q "Invalid read" "$VALGRIND_LOG" || grep -q "Invalid write" "$VALGRIND_LOG"; then
    fail "Invalid read/write gefunden" "$(grep -E "Invalid read|Invalid write" "$VALGRIND_LOG" | head -5)"
else
    pass "Keine Invalid Reads/Writes"
fi

rm -f "$VALGRIND_LOG"

# Test 2: Use of uninitialised values
echo ""
log "Test 2: Keine Verwendung von nicht initialisierten Werten"

VALGRIND_LOG=$(mktemp)
vg --tool=memcheck --leak-check=summary --track-origins=yes --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nposition startpos\ngo depth 10\nquit' 2>&1

if grep -q "Conditional jump or move depends on uninitialised value" "$VALGRIND_LOG"; then
    fail "Verwendung von nicht initialisierten Werten gefunden" "$(grep "uninitialised value" "$VALGRIND_LOG" | head -3)"
else
    pass "Keine nicht initialisierten Werte verwendet"
fi

rm -f "$VALGRIND_LOG"

# Test 3: Overlapping source and destination in memcpy
echo ""
log "Test 3: Keine überlappenden memcpy-Operationen"

VALGRIND_LOG=$(mktemp)
vg --tool=memcheck --leak-check=summary --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nposition startpos\ngo depth 8\nquit' 2>&1

if grep -q "Source and destination overlap" "$VALGRIND_LOG"; then
    fail "Überlappende memcpy-Operation gefunden" "$(grep "overlap" "$VALGRIND_LOG")"
else
    pass "Keine überlappenden memcpy-Operationen"
fi

rm -f "$VALGRIND_LOG"

# Test 4: Mismatched free/delete
echo ""
log "Test 4: Keine inkonsistenten free/delete-Operationen"

VALGRIND_LOG=$(mktemp)
vg --tool=memcheck --leak-check=summary --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nposition startpos\ngo depth 6\nquit' 2>&1

if grep -q "Mismatched free()" "$VALGRIND_LOG" || grep -q "Invalid free()" "$VALGRIND_LOG"; then
    fail "Inkonsistente free/delete-Operation gefunden" "$(grep -E "Mismatched free|Invalid free" "$VALGRIND_LOG")"
else
    pass "Keine inkonsistenten free/delete-Operationen"
fi

rm -f "$VALGRIND_LOG"

# Test 5: Accessing memory after free
echo ""
log "Test 5: Kein Zugriff auf freigegebenen Speicher"

VALGRIND_LOG=$(mktemp)
vg --tool=memcheck --leak-check=summary --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nposition startpos\ngo depth 7\nucinewgame\nposition startpos\ngo depth 7\nquit' 2>&1

if grep -q "Invalid read of size" "$VALGRIND_LOG" || grep -q "Use-after-free" "$VALGRIND_LOG"; then
    fail "Zugriff auf freigegebenen Speicher gefunden" "$(grep -E "Invalid read|Use-after-free" "$VALGRIND_LOG" | head -3)"
else
    pass "Kein Zugriff auf freigegebenen Speicher"
fi

rm -f "$VALGRIND_LOG"

# Test 6: Memory access violations
echo ""
log "Test 6: Keine Speicherzugriffsverletzungen"

VALGRIND_LOG=$(mktemp)
vg --tool=memcheck --leak-check=summary --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nsetoption name Hash value 8\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1\ngo depth 8\nquit' 2>&1

if grep -q "segmentation fault" "$VALGRIND_LOG" || grep -q "invalid memory access" "$VALGRIND_LOG"; then
    fail "Speicherzugriffsverletzung gefunden" "$(grep -E "segmentation|invalid memory" "$VALGRIND_LOG")"
else
    pass "Keine Speicherzugriffsverletzungen"
fi

rm -f "$VALGRIND_LOG"

# Zusammenfassung
echo ""
echo "=========================================="
echo "Undefined Behavior Tests - Zusammenfassung"
echo "=========================================="
echo "Bestanden: $PASSED/$TOTAL"
echo "Fehlgeschlagen: $FAILED/$TOTAL"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ ALLE UNDEFINED BEHAVIOR TESTS BESTANDEN!${NC}"
    exit 0
else
    echo -e "${RED}❌ $FAILED UNDEFINED BEHAVIOR TEST(S) FEHLGESCHLAGEN${NC}"
    echo "Undefined Behavior gefunden - bitte beheben!"
    exit 1
fi
