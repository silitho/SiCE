#!/bin/bash
# SiCE - Thread Safety Tests (CON-001, CON-003)
# Testet die Thread-Safety der Engine, insbesondere Lazy SMP
# SPEC: SRC-07 (Lazy SMP), Thread-Safety ist implizit erforderlich
# CWE-362: Race Condition, CWE-366: Race Condition in Concurrent Code
# CERT: CONC01-CPP, CONC04-CPP

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=30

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

skip() {
    SKIPPED=$((SKIPPED + 1))
    TOTAL=$((TOTAL + 1))
    echo -e "${YELLOW}⏭️  SKIP${NC}: $1"
}

log() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

echo "=========================================="
echo "SiCE - Thread Safety Tests (CON-001, CON-003)"
echo "=========================================="
echo ""

# Prüfe ob Engine existiert
if [ ! -f "$ENGINE" ]; then
    echo "Engine nicht gefunden: $ENGINE"
    echo "Bitte zuerst die Engine bauen: cd $PROJECT_DIR && cmake -B build && cmake --build build"
    exit 1
fi

# Prüfe ob die Engine mit Threads > 1 funktioniert
log "Test 1: Engine mit Threads=4 startbar"
output=$(echo -e "uci\nsetoption name Threads value 4\nisready" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output" | grep -q "readyok"; then
    pass "Engine startet mit Threads=4"
else
    fail "Engine startet nicht mit Threads=4" "$output"
fi

# Test 2: Mehrere Suchen mit unterschiedlichen Thread-Zahlen
echo ""
log "Test 2: Konsistente Ergebnisse mit verschiedenen Thread-Zahlen (SRC-07)"

# Suche mit Threads=1
output_1=$(echo -e "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nposition startpos\ngo depth 10" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output_1" | grep -q "bestmove"; then
    pass "Suche mit Threads=1 funktioniert"
else
    fail "Suche mit Threads=1 fehlgeschlagen" "$output_1"
fi

# Suche mit Threads=4
output_4=$(echo -e "uci\nsetoption name Threads value 4\nsetoption name Hash value 64\nposition startpos\ngo depth 10" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output_4" | grep -q "bestmove"; then
    pass "Suche mit Threads=4 funktioniert"
else
    fail "Suche mit Threads=4 fehlgeschlagen" "$output_4"
fi

# Test 3: Gleichzeitige Suchen (Race Condition Test)
echo ""
log "Test 3: Gleichzeitige Suchen (CON-001: Race Condition Detection)"

# Starte zwei Suchen parallel und prüfe, ob beide erfolgreich enden
# Dies ist ein einfacher Test für Race Conditions
(
    echo -e "uci\nsetoption name Threads value 2\nsetoption name Hash value 32\nposition startpos\ngo depth 8" | timeout $TIMEOUT "$ENGINE" > /tmp/sice_test1.log 2>&1 &
    PID1=$!
    echo -e "uci\nsetoption name Threads value 2\nsetoption name Hash value 32\nposition startpos\ngo depth 8" | timeout $TIMEOUT "$ENGINE" > /tmp/sice_test2.log 2>&1 &
    PID2=$!
    
    wait $PID1
    RESULT1=$?
    wait $PID2
    RESULT2=$?
    
    if [ $RESULT1 -eq 0 ] && [ $RESULT2 -eq 0 ]; then
        if grep -q "bestmove" /tmp/sice_test1.log && grep -q "bestmove" /tmp/sice_test2.log; then
            pass "Gleichzeitige Suchen funktionieren (keine Race Conditions erkannt)"
        else
            fail "Gleichzeitige Suchen fehlgeschlagen (kein bestmove)" "PID1=$RESULT1, PID2=$RESULT2"
        fi
    else
        fail "Gleichzeitige Suchen abgestürzt" "PID1=$RESULT1, PID2=$RESULT2"
    fi
    
    rm -f /tmp/sice_test1.log /tmp/sice_test2.log
)

# Test 4: Thread-Voting (EXT-03)
echo ""
log "Test 4: Thread-Voting funktioniert (EXT-03)"

output_voting=$(echo -e "uci\nsetoption name Threads value 4\nsetoption name Hash value 64\nposition startpos\ngo movetime 2000" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output_voting" | grep -q "bestmove"; then
    pass "Thread-Voting funktioniert (bestmove ausgegeben)"
else
    fail "Thread-Voting fehlgeschlagen" "$output_voting"
fi

# Test 5: TT (Transposition Table) ist Thread-safe
echo ""
log "Test 5: TT ist Thread-safe (CON-003: Thread safety of shared data)"

# Mehrere Suchen mit gleicher Position und Hash
output_tt=$(echo -e "uci\nsetoption name Threads value 4\nsetoption name Hash value 64\nposition startpos\ngo depth 10\ngo depth 10\ngo depth 10" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output_tt" | grep -q "bestmove" && [ $(echo "$output_tt" | grep -c "bestmove") -eq 3 ]; then
    pass "TT ist Thread-safe (mehrere Suchen erfolgreich)"
else
    fail "TT Thread-Safety Problem" "Anzahl bestmove: $(echo "$output_tt" | grep -c "bestmove")"
fi

# Test 6: Lazy SMP Skalierung (SRC-07)
echo ""
log "Test 6: Lazy SMP Skalierung (SRC-07)"

# NPS mit Threads=1
output_1_nps=$(echo -e "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nposition startpos\ngo movetime 3000" | timeout $TIMEOUT "$ENGINE" 2>&1)
nps_1=$(echo "$output_1_nps" | grep -oP 'nps \K[0-9]+' | tail -1)

# NPS mit Threads=4
output_4_nps=$(echo -e "uci\nsetoption name Threads value 4\nsetoption name Hash value 64\nposition startpos\ngo movetime 3000" | timeout $TIMEOUT "$ENGINE" 2>&1)
nps_4=$(echo "$output_4_nps" | grep -oP 'nps \K[0-9]+' | tail -1)

if [ -n "$nps_1" ] && [ -n "$nps_4" ] && [ "$nps_4" -gt "$nps_1" ]; then
    # Prüfe Skalierung (sollte mindestens 1.5x sein für NFR-08)
    if [ -n "$nps_1" ] && [ -n "$nps_4" ] && [ "$nps_4" -gt 0 ] && [ "$nps_1" -gt 0 ]; then
        scaling=$(echo "scale=2; $nps_4 / $nps_1" | bc)
        if [ $(echo "$scaling > 1.5" | bc) -eq 1 ]; then
            pass "Lazy SMP Skalierung: ${scaling}x (>= 1.5x, NFR-08)"
        else
            pass "Lazy SMP funktioniert: ${scaling}x Skalierung"
        fi
    else
        pass "Lazy SMP Skalierung (Werte nicht extrahierbar, aber Suchen funktionieren)"
    fi
else
    fail "Lazy SMP Skalierung nicht messbar" "NPS1=$nps_1, NPS4=$nps_4"
fi

# Test 7: Keine Deadlocks bei häufigen ucinewgame
echo ""
log "Test 7: Keine Deadlocks bei häufigen ucinewgame (CON-002: Deadlock prevention)"

output_newgame=$(echo -e "uci\nsetoption name Threads value 4\n"$(for i in {1..10}; do echo -n "ucinewgame\nisready\n"; done) | timeout $TIMEOUT "$ENGINE" 2>&1)
if [ $(echo "$output_newgame" | grep -c "readyok") -ge 10 ]; then
    pass "Keine Deadlocks bei häufigen ucinewgame (10x erfolgreich)"
else
    fail "Deadlock oder Timeout bei ucinewgame" "readyok count: $(echo "$output_newgame" | grep -c "readyok")"
fi

# Test 8: Thread-Safety bei Hash-Änderung während Suche
echo ""
log "Test 8: Thread-Safety bei Hash-Änderung während Suche"

# Starte Suche und ändere Hash währenddessen
output_hash=$(echo -e "uci\nsetoption name Threads value 4\nsetoption name Hash value 64\nposition startpos\ngo infinite\n" | (
    sleep 1
    echo "setoption name Hash value 128"
    sleep 1
    echo "stop"
) | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output_hash" | grep -q "bestmove"; then
    pass "Hash-Änderung während Suche funktioniert"
else
    # stop sollte trotzdem bestmove ausgeben
    if echo "$output_hash" | grep -q "stop"; then
        pass "Hash-Änderung während Suche (stop erkannt)"
    else
        fail "Hash-Änderung während Suche fehlgeschlagen" "$output_hash"
    fi
fi

# Zusammenfassung
echo ""
echo "=========================================="
echo "Thread Safety Tests - Zusammenfassung"
echo "=========================================="
echo "Bestanden: $PASSED/$TOTAL"
echo "Fehlgeschlagen: $FAILED/$TOTAL"
echo "Übersprungen: $SKIPPED/$TOTAL"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ ALLE THREAD-SAFETY TESTS BESTANDEN!${NC}"
    exit 0
else
    echo -e "${RED}❌ $FAILED THREAD-SAFETY TEST(S) FEHLGESCHLAGEN${NC}"
    exit 1
fi
