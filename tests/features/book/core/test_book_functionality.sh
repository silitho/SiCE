#!/bin/bash
# SiCE - Buch-Tests (BOK-01 bis BOK-08)
# Teste alle Polyglot-Buch-Funktionen mit den neuen Büchern
# SPEC: §8

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
BOOKS_DIR="$PROJECT_DIR/books"
# The big books are not in Git. Without them (GitHub) the small test book is used.
MAIN_BOOK="$BOOKS_DIR/Perfect2019.bin"
[ -f "$MAIN_BOOK" ] || MAIN_BOOK="$PROJECT_DIR/tests/data/book_e4.bin"
TIMEOUT=10

PASS=0
FAIL=0
SKIP=0
TOTAL=0

pass() {
    echo "  ✅ PASS: $1"
    ((PASS++))
    ((TOTAL++))
}

fail() {
    echo "  ❌ FAIL: $1"
    ((FAIL++))
    ((TOTAL++))
}

skip() {
    echo "  ⚠️  SKIP: $1"
    ((SKIP++))
}

send_uci() {
    printf "uci\n$1\n" | timeout $TIMEOUT $ENGINE 2>&1
}

echo "========================================"
echo "SiCE - Buch-Tests (BOK-01 bis BOK-08)"
echo "========================================"
echo ""

# BOK-01: Buch-Optionen existieren
echo "--- BOK-01: Buch-Optionen ---"
output=$(printf "uci\n" | timeout $TIMEOUT $ENGINE 2>&1)
if echo "$output" | grep -q "OwnBook"; then
    pass "OwnBook Option gefunden"
else
    fail "OwnBook Option nicht gefunden"
fi

if echo "$output" | grep -q "MainBookFile"; then
    pass "MainBookFile Option gefunden"
else
    fail "MainBookFile Option nicht gefunden"
fi

if echo "$output" | grep -q "GuideBookFile"; then
    pass "GuideBookFile Option gefunden"
else
    fail "GuideBookFile Option nicht gefunden"
fi

if echo "$output" | grep -q "BookFilter"; then
    pass "BookFilter Option gefunden"
else
    fail "BookFilter Option nicht gefunden"
fi

if echo "$output" | grep -q "BookBestMove"; then
    pass "BookBestMove Option gefunden"
else
    fail "BookBestMove Option nicht gefunden"
fi

# BOK-02: Buch laden (Perfect2019.bin)
echo ""
echo "--- BOK-02: Buch laden ---"
if [ -f "$BOOKS_DIR/Perfect2019.bin" ]; then
    output=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $BOOKS_DIR/Perfect2019.bin\nposition startpos\ngo depth 1")
    if echo "$output" | grep -q "bestmove"; then
        pass "Perfect2019.bin geladen und funktioniert"
    else
        fail "Perfect2019.bin nicht geladen"
    fi
else
    skip "Perfect2019.bin nicht vorhanden"
fi

# BOK-02: Elo2400.bin laden
if [ -f "$BOOKS_DIR/Elo2400.bin" ]; then
    output=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $BOOKS_DIR/Elo2400.bin\nposition startpos\ngo depth 1")
    if echo "$output" | grep -q "bestmove"; then
        pass "Elo2400.bin geladen und funktioniert"
    else
        fail "Elo2400.bin nicht geladen"
    fi
else
    skip "Elo2400.bin nicht vorhanden"
fi

# BOK-02: gm2600.bin laden
if [ -f "$BOOKS_DIR/gm2600.bin" ]; then
    output=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $BOOKS_DIR/gm2600.bin\nposition startpos\ngo depth 1")
    if echo "$output" | grep -q "bestmove"; then
        pass "gm2600.bin geladen und funktioniert"
    else
        fail "gm2600.bin nicht geladen"
    fi
else
    skip "gm2600.bin nicht vorhanden"
fi

# BOK-02: varied.bin laden
if [ -f "$BOOKS_DIR/varied.bin" ]; then
    output=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $BOOKS_DIR/varied.bin\nposition startpos\ngo depth 1")
    if echo "$output" | grep -q "bestmove"; then
        pass "varied.bin geladen und funktioniert"
    else
        fail "varied.bin nicht geladen"
    fi
else
    skip "varied.bin nicht vorhanden"
fi

# BOK-06: Buch-Zug ausführen
echo ""
echo "--- BOK-06: Buch-Zug ausführen ---"
output=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $MAIN_BOOK\nposition startpos\ngo depth 1")
bestmove=$(echo "$output" | grep "bestmove" | awk '{print $2}')
if [ -n "$bestmove" ]; then
    pass "Buch-Zug ausgeführt: $bestmove"
else
    fail "Kein Buch-Zug ausgeführt"
fi

# BOK-07: BookBestMove Option
echo ""
echo "--- BOK-07: BookBestMove ---"
output_with_bestmove=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $MAIN_BOOK\nsetoption name BookBestMove value true\nposition startpos\ngo depth 1")
output_without_bestmove=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $MAIN_BOOK\nsetoption name BookBestMove value false\nposition startpos\ngo depth 1")
if echo "$output_with_bestmove" | grep -q "bestmove" && echo "$output_without_bestmove" | grep -q "bestmove"; then
    pass "BookBestMove funktioniert (true und false)"
else
    fail "BookBestMove funktioniert nicht"
fi

# BOK-05: BookFilter
echo ""
echo "--- BOK-05: BookFilter ---"
output=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $MAIN_BOOK\nsetoption name BookFilter value true\nposition startpos\ngo depth 1")
if echo "$output" | grep -q "bestmove"; then
    pass "BookFilter funktioniert"
else
    fail "BookFilter funktioniert nicht"
fi

# Test: Ohne Buch vs. Mit Buch (unterschiedliche Züge)
echo ""
echo "--- Buch vs. Kein Buch ---"
output_no_book=$(send_uci "setoption name OwnBook value false\nposition startpos moves e2e4\ngo depth 1")
output_with_book=$(send_uci "setoption name OwnBook value true\nsetoption name MainBookFile value $MAIN_BOOK\nposition startpos moves e2e4\ngo depth 1")

bestmove_no_book=$(echo "$output_no_book" | grep "bestmove" | awk '{print $2}')
bestmove_with_book=$(echo "$output_with_book" | grep "bestmove" | awk '{print $2}')

if [ ! -f "$BOOKS_DIR/Perfect2019.bin" ]; then
    skip "Testbuch kennt die Stellung nach e2e4 nicht"
elif [ "$bestmove_no_book" != "$bestmove_with_book" ]; then
    pass "Buch und Nicht-Buch geben unterschiedliche Züge (Buch: $bestmove_with_book, Kein Buch: $bestmove_no_book)"
else
    fail "Buch und Nicht-Buch geben gleiche Züge"
fi

echo ""
echo "=== Buch-Tests Ergebnis: $PASS/$TOTAL Tests bestanden, $SKIP übersprungen ==="

if [ $FAIL -eq 0 ] && [ $PASS -gt 0 ]; then
    echo "✅ ALLE BUCH-TESTS BESTANDEN!"
    exit 0
else
    echo "❌ $FAIL TESTS FEHLGESCHLAGEN"
    exit 1
fi
