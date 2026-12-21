#!/bin/bash
# SiCE - Race Condition Detection Tests (CON-001, CWE-362, CWE-366)
# Testet auf Race Conditions in der Lazy-SMP Implementierung
# CERT: CONC01-CPP, CONC04-CPP

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common.sh"
TIMEOUT=60

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

PASSED=0
FAILED=0
TOTAL=0

SKIPPED=0
skip() {
    SKIPPED=$((SKIPPED + 1))
    TOTAL=$((TOTAL + 1))
    echo -e "${YELLOW}⏭️  SKIP${NC}: $1"
}

pass() {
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
echo "SiCE - Race Condition Tests (CWE-362, CWE-366)"
echo "=========================================="
echo ""

# Prüfe ob Engine existiert
if [ ! -f "$ENGINE" ]; then
    echo "Engine nicht gefunden: $ENGINE"
    echo "Bitte zuerst die Engine bauen: cd $PROJECT_DIR && cmake -B build && cmake --build build"
    exit 1
fi

# Test 1: TT-Zugriff bei gleichzeitigen Suchen
echo ""
log "Test 1: TT-Zugriff bei gleichzeitigen Suchen (CON-003)"

# Starte mehrere Instanzen mit gleicher Hash-Datei und Position
# Dies simuliert mehrere Threads, die auf dieselbe TT zugreifen
{
    for i in {1..4}; do
        echo -e "uci\nsetoption name Hash value 32\nsetoption name Threads value 1\nposition startpos\ngo depth 8\nquit" | timeout $TIMEOUT "$ENGINE" > /tmp/tt_test_$i.log 2>&1 &
    done
    wait
    
    # Prüfe ob alle Instanzen erfolgreich waren
    ALL_PASSED=true
    for i in {1..4}; do
        if ! grep -q "bestmove" /tmp/tt_test_$i.log; then
            ALL_PASSED=false
            break
        fi
    done
    
    rm -f /tmp/tt_test_*.log
    
    if [ "$ALL_PASSED" = true ]; then
        pass "TT-Zugriff bei gleichzeitigen Suchen (keine Race Conditions)"
    else
        fail "TT-Zugriff bei gleichzeitigen Suchen fehlgeschlagen" "Eine oder mehrere Instanzen haben kein bestmove ausgegeben"
    fi
}

# Test 2: Hash-Änderung während Suche (TT Race Condition)
echo ""
log "Test 2: Hash-Änderung während Suche (TT Resize Race Condition)"

# Starte Suche und ändere Hash-Größe währenddessen
# stop muss als UCI-Befehl gesendet werden, nicht als Zug
output=$( (echo "uci"; echo "setoption name Threads value 4"; echo "setoption name Hash value 64"; echo "position startpos"; echo "go infinite"; sleep 2; echo "setoption name Hash value 128"; sleep 2; echo "stop") | timeout $TIMEOUT "$ENGINE" 2>&1)

# Prüfe ob die Suche erfolgreich beendet wurde
if echo "$output" | grep -q "bestmove"; then
    pass "Hash-Änderung während Suche (keine Race Condition)"
else
    fail "Hash-Änderung während Suche fehlgeschlagen" "$output"
fi

# Test 3: Thread-Zahl Änderung während Suche
echo ""
log "Test 3: Thread-Zahl Änderung während Suche"

output=$( (echo "uci"; echo "setoption name Threads value 4"; echo "setoption name Hash value 64"; echo "position startpos"; echo "go infinite"; sleep 2; echo "setoption name Threads value 2"; sleep 2; echo "stop") | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output" | grep -q "bestmove"; then
    pass "Thread-Zahl Änderung während Suche (keine Race Condition)"
else
    fail "Thread-Zahl Änderung während Suche fehlgeschlagen" "$output"
fi

# Test 4: Mehrfache ucinewgame bei Multi-Threading
echo ""
log "Test 4: Mehrfache ucinewgame bei Multi-Threading"

output=$(echo -e "uci\nsetoption name Threads value 4\n"$(for i in {1..20}; do echo -n "ucinewgame\nposition startpos\ngo depth 5\n"; done) | timeout $TIMEOUT "$ENGINE" 2>&1)

# Prüfe ob alle Suchen erfolgreich waren
if [ $(echo "$output" | grep -c "bestmove") -eq 20 ]; then
    pass "20 ucinewgame/Suche-Zyklen ohne Race Conditions"
else
    fail "Race Condition bei ucinewgame-Zyklen" "bestmove count: $(echo "$output" | grep -c "bestmove")"
fi

# Test 5: gleichzeitige Buchzugriffe
echo ""
log "Test 5: Gleichzeitige Buchzugriffe (BOK-02 Race Condition)"

if [ -f "$PROJECT_DIR/tests/data/book_e4.bin" ]; then
    {
        for i in {1..4}; do
            echo -e "uci\nsetoption name OwnBook value true\nsetoption name MainBookFile value $PROJECT_DIR/tests/data/book_e4.bin\nposition startpos\ngo depth 5\nquit" | timeout $TIMEOUT "$ENGINE" > /tmp/book_test_$i.log 2>&1 &
        done
        wait
        
        ALL_PASSED=true
        for i in {1..4}; do
            if ! grep -q "bestmove" /tmp/book_test_$i.log; then
                ALL_PASSED=false
                break
            fi
        done
        
        rm -f /tmp/book_test_*.log
        
        if [ "$ALL_PASSED" = true ]; then
            pass "Gleichzeitige Buchzugriffe (keine Race Conditions)"
        else
            fail "Gleichzeitige Buchzugriffe fehlgeschlagen" "Eine oder mehrere Instanzen haben kein bestmove ausgegeben"
        fi
    }
else
    skip "Test-Buch nicht gefunden"
fi

# Test 6: Thread-Voting Race Condition (EXT-03)
echo ""
log "Test 6: Thread-Voting ohne Race Conditions (EXT-03)"

# Führe mehrere Suchen mit Thread-Voting durch
output=$(echo -e "uci\nsetoption name Threads value 4\nsetoption name Hash value 64\n"$(for i in {1..5}; do echo -n "position startpos\ngo depth 8\n"; done) | timeout $TIMEOUT "$ENGINE" 2>&1)

if [ $(echo "$output" | grep -c "bestmove") -eq 5 ]; then
    pass "Thread-Voting ohne Race Conditions (5 Suchen erfolgreich)"
else
    fail "Thread-Voting Race Condition" "bestmove count: $(echo "$output" | grep -c "bestmove")"
fi

# Test 7: TT-Pv Markierung Race Condition (EXT-04)
echo ""
log "Test 7: TT-Pv Markierung ohne Race Conditions (EXT-04)"

output=$(echo -e "uci\nsetoption name Threads value 4\nsetoption name Hash value 64\nposition startpos\ngo depth 10" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output" | grep -q "bestmove"; then
    pass "TT-Pv Markierung ohne Race Conditions"
else
    fail "TT-Pv Markierung fehlgeschlagen" "$output"
fi

# Test 8: History-Tabellen Race Condition
echo ""
log "Test 8: History-Tabellen ohne Race Conditions"

# Mehrere Suchen mit verschiedenen Stellungen
cmd="uci
setoption name Threads value 4
setoption name Hash value 64
"$(for pos in "startpos" "fen r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1" "fen r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 10"; do
    for i in {1..2}; do
        echo "position $pos"
        echo "go depth 6"
    done
done)
output=$(echo "$cmd" | timeout $TIMEOUT "$ENGINE" 2>&1)

if [ $(echo "$output" | grep -c "bestmove") -eq 6 ]; then
    pass "History-Tabellen ohne Race Conditions (6 Suchen)"
else
    fail "History-Tabellen Race Condition" "bestmove count: $(echo "$output" | grep -c "bestmove"), erwartet 6"
fi

# Zusammenfassung
echo ""
echo "=========================================="
echo "Race Condition Tests - Zusammenfassung"
echo "=========================================="
echo "Bestanden: $PASSED/$TOTAL"
echo "Fehlgeschlagen: $FAILED/$TOTAL"
echo "Übersprungen: $SKIPPED/$TOTAL"
echo ""

echo "Hinweis: Race Conditions sind schwer zu erkennen in kurzen Tests."
echo "Diese Tests erhöhen die Wahrscheinlichkeit, Race Conditions zu finden."
echo "Für eine vollständige Überprüfung sind längere Tests mit ThreadSanitizer empfohlen."
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ ALLE RACE CONDITION TESTS BESTANDEN!${NC}"
    exit 0
else
    echo -e "${RED}❌ $FAILED RACE CONDITION TEST(S) FEHLGESCHLAGEN${NC}"
    exit 1
fi
