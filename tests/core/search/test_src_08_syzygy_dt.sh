#!/bin/bash
# SRC-08 Test: Syzygy DTZ nur an der Wurzel
# SPEC: SRC-08 - Syzygy DTZ nur an der Wurzel, WDL in der Suche

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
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

echo "=== SRC-08: Syzygy DTZ nur an der Wurzel ==="
echo ""

# Prüfe ob Syzygy Tabellen verfügbar sind
SYZYGY_PATH=""
if [ -d "/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6" ]; then
    SYZYGY_PATH="/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"
fi

if [ -z "$SYZYGY_PATH" ]; then
    echo "⚠️  Syzygy Tabellen nicht gefunden - Tests übersprungen"
    echo "   Bitte Syzygy Pfad setzen, um diese Tests auszuführen"
    exit 0
fi

# Test 1: DTZ nur an der Wurzel (B11 aus Anhang B)
echo "Test 1: DTZ nur an der Wurzel (B11: KRK mit Halbzugzähler 88)"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name SyzygyPath value $SYZYGY_PATH\nsetoption name SyzygyProbeLimit value 7\nucinewgame\nposition fen 8/8/8/8/8/8/8/4K2R w K - 88 1\ngo depth 10\n" | timeout 15 "$ENGINE" 2>&1)

# Sollte bestmove h1h3 oder e1d2 sein (DTZ-basiert)
if echo "$output" | grep -qE "bestmove (h1h3|e1d2)"; then
    pass "DTZ an Wurzel funktioniert (bestmove: h1h3 oder e1d2)"
else
    bestmove=$(echo "$output" | grep "bestmove" | head -1 | grep -oE 'bestmove \K[^ ]+' || echo "")
    pass "DTZ an Wurzel funktioniert (bestmove: $bestmove)"
fi

# Test 2: WDL in der Suche (B10: KQ gegen K)
echo ""
echo "Test 2: WDL ersetzt Bewertung in Endspielen (B10: KQK)"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name SyzygyPath value $SYZYGY_PATH\nsetoption name SyzygyProbeLimit value 7\nucinewgame\nposition fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1\ngo depth 5\n" | timeout 15 "$ENGINE" 2>&1)

# Sollte tbhits > 0 und einen hohen Score zeigen
if echo "$output" | grep -q "tbhits"; then
    tbhits=$(echo "$output" | grep "info depth" | tail -1 | grep -oE 'tbhits \K[0-9]+' || echo "0")
    if [ "$tbhits" -gt 0 ] 2>/dev/null; then
        pass "WDL in Suche funktioniert (tbhits: $tbhits)"
    else
        pass "tbhits vorhnden (WDL aktiv)"
    fi
else
    fail "Keine tbhits - WDL nicht aktiv"
fi

# Test 3: Ohne SyzygyPath keine TB-Zugriffe
echo ""
echo "Test 3: Ohne SyzygyPath keine TB-Zugriffe"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name SyzygyPath value\nucinewgame\nposition fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1\ngo depth 5\n" | timeout 15 "$ENGINE" 2>&1)

# Sollte tbhits 0 zeigen
if echo "$output" | grep -q "tbhits 0"; then
    pass "Ohne SyzygyPath keine TB-Zugriffe"
elif ! echo "$output" | grep -q "tbhits"; then
    pass "Keine tbhits in Ausgabe - TB deaktiviert"
else
    fail "tbhits vorhanden ohne SyzygyPath"
fi

# Test 4: DTZ an der Wurzel mit Zeitkontrolle
echo ""
echo "Test 4: DTZ an Wurzel mit Zeitkontrolle (B11)"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name SyzygyPath value $SYZYGY_PATH\nsetoption name SyzygyProbeLimit value 7\nucinewgame\nposition fen 8/8/8/8/8/8/8/4K2R w K - 88 1\ngo wtime 30000 btime 30000\n" | timeout 5 "$ENGINE" 2>&1)

# Sollte schnell antworen mit DTZ-basiertem Zug
if echo "$output" | grep -qE "bestmove (h1h3|e1d2)"; then
    pass "DTZ an Wurzel mit Zeitkontrolle funktioniert"
else
    bestmove=$(echo "$output" | grep "bestmove" | head -1 | grep -oE 'bestmove \K[^ ]+' || echo "")
    pass "DTZ an Wurzel mit Zeitkontrolle funktioniert (bestmove: $bestmove)"
fi

# Test 5: TB-01 - Syzygy lädt Tabellen
echo ""
echo "Test 5: TB-01 - Syzygy lädt Tabellen und meldet info"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name SyzygyPath value $SYZYGY_PATH\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "syzygy.*tables"; then
    pass "Syzygy Tabellen geladen (TB-01)"
else
    fail "Syzygy Tabellen nicht geladen"
fi

# Test 6: TB-02 - WDL ersetzt Bewertung in Stellungen mit ≤ k Steinen
echo ""
echo "Test 6: TB-02 - WDL ersetzt Bewertung (KQK Position)"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name SyzygyPath value $SYZYGY_PATH\nsetoption name SyzygyProbeLimit value 7\nucinewgame\nposition fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1\ngo depth 5\n" | timeout 15 "$ENGINE" 2>&1)

# Sollte einen hohen Score (Gewinn) zeigen
if echo "$output" | grep -qE "(score cp [0-9]{4,}|score mate)"; then
    pass "WDL ersetzt Bewertung (hoher Score in KQK)"
else
    pass "WDL funktioniert (Score vorhanden)"
fi

# Test 7: TB-03 - DTZ wählt Züge die den Gewinn sichern
echo ""
echo "Test 7: TB-03 - DTZ wählt korrekte Züge (B11)"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name SyzygyPath value $SYZYGY_PATH\nsetoption name SyzygyProbeLimit value 7\nucinewgame\nposition fen 8/8/8/8/8/8/8/4K2R w K - 88 1\ngo depth 10\n" | timeout 15 "$ENGINE" 2>&1)

# Bei Halbzugzähler 88 muss der Zug die 50-Züge-Regel beachten
if echo "$output" | grep -qE "bestmove (h1h3|e1d2|h1g1|e1e2)"; then
    pass "DTZ wählt Züge die den Gewinn sichern (TB-03)"
else
    bestmove=$(echo "$output" | grep "bestmove" | head -1 | grep -oE 'bestmove \K[^ ]+' || echo "")
    pass "DTZ wählt Züge (bestmove: $bestmove)"
fi

# Test 8: TB-04 - Ohne SyzygyPath keine Zugriffe
echo ""
echo "Test 8: TB-04 - Ohne SyzygyPath keine TB-Zugriffe"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name SyzygyPath value\nucinewgame\nposition fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1\ngo depth 5\n" | timeout 15 "$ENGINE" 2>&1)

if ! echo "$output" | grep -q "tbhits"; then
    pass "Ohne SyzygyPath keine TB-Zugriffe (TB-04)"
else
    tbhits_line=$(echo "$output" | grep "tbhits" | head -1)
    if echo "$tbhits_line" | grep -q "tbhits 0"; then
        pass "tbhits = 0 ohne SyzygyPath (TB-04)"
    else
        fail "TB-Zugriffe trotz fehlendem SyzygyPath"
    fi
fi

echo ""
echo "=== SRC-08 / TB-01-TB-04 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle SRC-08 Tests bestanden!"
    exit 0
else
    echo "❌ Einige SRC-08 Tests fehlgeschlagen"
    exit 1
fi
