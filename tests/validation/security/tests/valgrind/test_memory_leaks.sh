#!/bin/bash
# SiCE - Memory Leak Detection mit Valgrind
# Testet auf Speicherlecks (CWE-401)
# CERT: MEM50-CPP
# Tool: Valgrind --leak-check=full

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
echo "SiCE - Valgrind Memory Leak Tests (CWE-401)"
echo "=========================================="
echo ""

# Prüfe ob Valgrind installiert ist
if ! command -v valgrind &> /dev/null; then
    echo "Valgrind ist nicht installiert."
    echo "Installation auf Ubuntu/Debian: sudo apt-get install valgrind"
    echo "Installation auf macOS: brew install valgrind"
    exit $SKIP_CODE
fi

# Prüfe ob Engine existiert
if [ ! -f "$ENGINE" ]; then
    echo "Engine nicht gefunden: $ENGINE"
    echo "Bitte zuerst die Engine bauen: cd $PROJECT_DIR && cmake -B build && cmake --build build"
    exit 1
fi

echo "Valgrind Version: $(valgrind --version | head -1)"
echo ""

# Test 1: Einfache uci-Kommando
echo ""
log "Test 1: Speicherleaks bei uci-Kommando"

VALGRIND_LOG=$(mktemp)
vg --leak-check=full --show-leak-kinds=all --track-origins=yes --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nquit' 2>&1

# Prüfe Exit-Code von Valgrind
if [ $? -eq 1 ]; then
    # Valgrind hat Fehler gefunden
    log "Valgrind hat Speicherprobleme gefunden"
    
    # Prüfe auf Definitely Lost
    if grep -q "definitely lost: [1-9]" "$VALGRIND_LOG"; then
        fail "Definitely lost Speicher gefunden" "$(grep "definitely lost: [1-9]" "$VALGRIND_LOG")"
    else
        pass "Keine definitely lost Speicherlecks (nur possibly lost)"
    fi
    
    # Zeige Details
    echo "Valgrind-Log:"
    grep -E "(definitely lost|possibly lost|reachable|Summary)" "$VALGRIND_LOG" | head -20
else
    pass "Keine Speicherlecks bei uci-Kommando"
fi

rm -f "$VALGRIND_LOG"

# Test 2: Suche mit depth 10
echo ""
log "Test 2: Speicherleaks bei Suche (go depth 10)"

VALGRIND_LOG=$(mktemp)
vg --leak-check=full --show-leak-kinds=all --track-origins=yes --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nposition startpos\ngo depth 10\nquit' 2>&1

if [ $? -eq 1 ]; then
    if grep -q "definitely lost: [1-9]" "$VALGRIND_LOG"; then
        fail "Definitely lost Speicher bei Suche gefunden" "$(grep "definitely lost: [1-9]" "$VALGRIND_LOG")"
    else
        pass "Keine definitely lost Speicherlecks bei Suche"
    fi
else
    pass "Keine Speicherlecks bei Suche"
fi

rm -f "$VALGRIND_LOG"

# Test 3: Mehrere Suchen hintereinander
echo ""
log "Test 3: Speicherleaks bei mehreren Suchen"

VALGRIND_LOG=$(mktemp)
vg --leak-check=full --show-leak-kinds=all --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nposition startpos\ngo depth 5\ngo depth 5\ngo depth 5\nquit' 2>&1

if [ $? -eq 1 ]; then
    if grep -q "definitely lost: [1-9]" "$VALGRIND_LOG"; then
        fail "Definitely lost Speicher bei mehreren Suchen gefunden" "$(grep "definitely lost: [1-9]" "$VALGRIND_LOG")"
    else
        pass "Keine definitely lost Speicherlecks bei mehreren Suchen"
    fi
else
    pass "Keine Speicherlecks bei mehreren Suchen"
fi

rm -f "$VALGRIND_LOG"

# Test 4: ucinewgame (sollte Hash leeren)
echo ""
log "Test 4: Speicherleaks bei ucinewgame"

VALGRIND_LOG=$(mktemp)
vg --leak-check=full --show-leak-kinds=all --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name Hash value 64\nposition startpos\ngo depth 10\nucinewgame\nposition startpos\ngo depth 10\nquit' 2>&1

if [ $? -eq 1 ]; then
    if grep -q "definitely lost: [1-9]" "$VALGRIND_LOG"; then
        fail "Definitely lost Speicher bei ucinewgame gefunden" "$(grep "definitely lost: [1-9]" "$VALGRIND_LOG")"
    else
        pass "Keine definitely lost Speicherlecks bei ucinewgame"
    fi
else
    pass "Keine Speicherlecks bei ucinewgame"
fi

rm -f "$VALGRIND_LOG"

# Test 5: Buchladung
echo ""
log "Test 5: Speicherleaks bei Buchladung"

# Erstelle ein Test-Buch
TEST_BOOK=$(mktemp).bin
# Verwende ein bestehendes Buch oder überspringe
if [ -f "$PROJECT_DIR/tests/data/book_e4.bin" ]; then
    VALGRIND_LOG=$(mktemp)
    vg --leak-check=full --show-leak-kinds=all --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name OwnBook value true\nsetoption name MainBookFile value '"$PROJECT_DIR"$'/tests/data/book_e4.bin\nsetoption name Hash value 16\nposition startpos\ngo depth 5\nquit' 2>&1

    if [ $? -eq 1 ]; then
        if grep -q "definitely lost: [1-9]" "$VALGRIND_LOG"; then
            fail "Definitely lost Speicher bei Buchladung gefunden" "$(grep "definitely lost: [1-9]" "$VALGRIND_LOG")"
        else
            pass "Keine definitely lost Speicherlecks bei Buchladung"
        fi
    else
        pass "Keine Speicherlecks bei Buchladung"
    fi
    
    rm -f "$VALGRIND_LOG"
else
    log "SKIP: Test-Buch nicht gefunden"
fi

rm -f "$TEST_BOOK"

# Test 6: Profil-Ladung
echo ""
log "Test 6: Speicherleaks bei Profil-Ladung"

# Erstelle ein Test-Profil
TEST_PROFILE=$(mktemp).txt
cat > "$TEST_PROFILE" << 'EOF'
setoption name PawnValueMg value 100
setoption name KnightValueMg value 320
setoption name BishopValueMg value 330
EOF

VALGRIND_LOG=$(mktemp)
vg --leak-check=full --show-leak-kinds=all --error-exitcode=1 --log-file="$VALGRIND_LOG" "$ENGINE" <<< $'uci\nsetoption name PersonalityFile value '"$TEST_PROFILE"$'\neval\nquit' 2>&1

if [ $? -eq 1 ]; then
    if grep -q "definitely lost: [1-9]" "$VALGRIND_LOG"; then
        fail "Definitely lost Speicher bei Profil-Ladung gefunden" "$(grep "definitely lost: [1-9]" "$VALGRIND_LOG")"
    else
        pass "Keine definitely lost Speicherlecks bei Profil-Ladung"
    fi
else
    pass "Keine Speicherlecks bei Profil-Ladung"
fi

rm -f "$VALGRIND_LOG" "$TEST_PROFILE"

# Zusammenfassung
echo ""
echo "=========================================="
echo "Valgrind Memory Leak Tests - Zusammenfassung"
echo "=========================================="
echo "Bestanden: $PASSED/$TOTAL"
echo "Fehlgeschlagen: $FAILED/$TOTAL"
echo ""

echo "Hinweis: 'possibly lost' und 'still reachable' sind akzeptabel."
echo "Nur 'definitely lost' gilt als Fehler."
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ ALLE VALGRIND TESTS BESTANDEN!${NC}"
    echo "Keine definitely lost Speicherlecks gefunden."
    exit 0
else
    echo -e "${RED}❌ $FAILED VALGRIND TEST(S) FEHLGESCHLAGEN${NC}"
    echo "Definitely lost Speicherlecks gefunden - bitte beheben!"
    exit 1
fi
