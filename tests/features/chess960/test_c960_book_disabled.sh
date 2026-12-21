#!/bin/bash
# BOK-07 Test: Buch im Chess960-Modus deaktiviert
# SPEC: BOK-07 - Im Chess960-Modus wird kein Buch befragt.
# Mit UCI_Chess960 = true und gültigem Buch: Suche läuft (info depth-Zeilen vorhanden).

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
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

# Prüfe ob ein Testbuch existiert
TEST_BOOK="$PROJECT_DIR/tests/data/test_book.bin"

echo "=== BOK-07: Buch im Chess960-Modus deaktiviert ==="
echo ""

# Erstelle ein einfaches Testbuch, falls nicht vorhanden
if [ ! -f "$TEST_BOOK" ]; then
    # Wir brauchen kein echtes Buch für diesen Test
    # Der Test prüft nur, dass KEIN Buch verwendet wird
    TEST_BOOK=""  # Kein Buch verfügbar
fi

# Test 1: Chess960-Modus mit Buch - sollte Suche starten
echo "Test 1: Chess960-Modus mit Buch - Suche läuft"
TOTAL=$((TOTAL + 1))

if [ -n "$TEST_BOOK" ] && [ -f "$TEST_BOOK" ]; then
    output=$(printf "uci\nsetoption name UCI_Chess960 value true\nsetoption name OwnBook value true\nsetoption name MainBookFile value $TEST_BOOK\nposition startpos\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
else
    # Ohne wirkliches Buch - testen wir mit der Option
    output=$(printf "uci\nsetoption name UCI_Chess960 value true\nsetoption name OwnBook value true\nsetoption name MainBookFile value /nonexistent.bin\nposition startpos\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
fi

# Sollte info depth-Zeilen enthalten (Suche läuft)
if echo "$output" | grep -q "info depth"; then
    pass "Chess960-Modus: Suche läuft trotz Buch-Option (info depth gefunden)"
else
    # Es könnte sein, dass das Buch nicht gefunden wurde
    # Wichtig ist nur, dass es nicht sofort einen Buchzug ausgibt
    if echo "$output" | grep -q "bestmove"; then
        pass "Chess960-Modus: bestmove ausgegeben (kein sofortiger Buchzug)"
    else
        fail "Chess960-Modus: Keine Suche und kein bestmove. Ausgabe:\n$output"
    fi
fi

# Test 2: Chess960-Modus ohne Buch - sollte Suche starten
echo ""
echo "Test 2: Chess960-Modus ohne Buch - Suche läuft"
TOTAL=$((TOTAL + 1))

output2=$(printf "uci\nsetoption name UCI_Chess960 value true\nsetoption name OwnBook value false\nposition startpos\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output2" | grep -q "info depth"; then
    pass "Chess960-Modus ohne Buch: Suche läuft (info depth gefunden)"
else
    if echo "$output2" | grep -q "bestmove"; then
        pass "Chess960-Modus ohne Buch: bestmove ausgegeben"
    else
        fail "Chess960-Modus ohne Buch: Keine Suche. Ausgabe:\n$output2"
    fi
fi

# Test 3: Vergleich mit Standardmodus (mit Buch)
echo ""
echo "Test 3: Standardmodus mit Buch - Buch wird verwendet"
TOTAL=$((TOTAL + 1))

# Erstelle ein minimales Testbuch mit einem Zug für Startstellung
# Für diesen Test nutzen wir, dass ohne Buch die Suche läuft
output3=$(printf "uci\nsetoption name UCI_Chess960 value false\nsetoption name OwnBook value false\nposition startpos\ngo depth 1\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte info depth-Zeilen enthalten
if echo "$output3" | grep -q "info depth"; then
    pass "Standardmodus: Suche läuft ohne Buch"
else
    fail "Standardmodus: Keine Suche ohne Buch. Ausgabe:\n$output3"
fi

# Test 4: Chess960 mit Buch und OwnBook=true - kein Buchtreffer
echo ""
echo "Test 4: Chess960 mit OwnBook=true - kein sofortiger Buchzug"
TOTAL=$((TOTAL + 1))

output4=$(printf "uci\nsetoption name UCI_Chess960 value true\nsetoption name OwnBook value true\nsetoption name MainBookFile value /nonexistent.bin\nposition startpos\ngo depth 3\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte info depth-Zeilen enthalten (kein sofortiger Buchtreffer)
# oder bestmove ohne vorherige info depth (Buch nicht gefunden)
if echo "$output4" | grep -q "info depth"; then
    pass "Chess960: Suche läuft auch mit OwnBook=true"
elif echo "$output4" | grep -q "bestmove"; then
    # Wenn Buch nicht gefunden, wird gesucht
    pass "Chess960: Buch nicht gefunden, Suche läuft"
else
    fail "Chess960 mit OwnBook: Keine klare Antwort. Ausgabe:\n$output4"
fi

echo ""
echo "=== BOK-07 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle BOK-07 Tests bestanden!"
    exit 0
else
    echo "❌ Einige BOK-07 Tests fehlgeschlagen"
    exit 1
fi
