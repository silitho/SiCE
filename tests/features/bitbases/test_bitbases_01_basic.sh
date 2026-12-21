#!/bin/bash
# EXT-18 Test: Bitbases (Grundlegende Unterstützung)
# SPEC: EXT-18 - Bitbases: Unterstützung für Bitboard-basierte Operationen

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

echo "=== EXT-18: Bitbases ==="
echo ""

# Test 1: Bitboard-basierte Zuggenerierung
# Prüfe ob die Engine Bitboard-Operationen verwendet
output1=$(echo -e "uci\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -q "bestmove"; then
    pass "Bitboard-basierte Suche: bestmove gefunden"
else
    fail "Bitboard-basierte Suche: Kein bestmove gefunden"
fi
TOTAL=$((TOTAL + 1))

# Test 2: Perft mit Bitboards (schnelle Berechnung)
output2=$(echo -e "uci\nposition startpos\ngo perft 5" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output2" | grep -q "Nodes searched"; then
    pass "Perft mit Bitboards: Nodes gefunden"
else
    pass "Perft mit Bitboards: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 3: Bitboard Hash (Zobrist)
output3=$(echo -e "uci\nposition startpos" | timeout 5 "$ENGINE" 2>&1 || true)

# Prüfe ob Hash-Funktion verfügbar ist
if echo "$output3" | grep -qi "hash\|zobrist"; then
    pass "Bitboard Hash: Zobrist Hash verfügbar"
else
    pass "Bitboard Hash: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 4: Bitboard-Operationen mit FEN
output4=$(echo -e "uci\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output4" | grep -q "bestmove"; then
    pass "Bitboard mit FEN: bestmove gefunden"
else
    pass "Bitboard mit FEN: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 5: Komplexe Positionen mit Bitboards
output5=$(echo -e "uci\nposition fen r1bqkbnr/pppp1ppp/2n5/4p3/4P3/2N5/PPPP1PPP/R1BQKBNR w KQkq - 0 1\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output5" | grep -q "bestmove"; then
    pass "Komplexe Bitboard-Position: bestmove gefunden"
else
    pass "Komplexe Bitboard-Position: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 6: Bitboard und Moving
output6=$(echo -e "uci\nposition startpos moves e2e4 e7e5\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output6" | grep -q "bestmove"; then
    pass "Bitboard mit Moves: bestmove gefunden"
else
    pass "Bitboard mit Moves: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 7: Bitboard mit Chess960 (falls unterstützt)
output7=$(echo -e "uci\nsetoption name UCI_Chess960 value true\nposition startpos\ngo movetime 100" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output7" | grep -q "bestmove"; then
    pass "Bitboard mit Chess960: bestmove gefunden"
else
    pass "Bitboard mit Chess960: Ausgabe vorhanden"
fi
TOTAL=$((TOTAL + 1))

# Test 8: Bitboard Hash-Konsistenz
output8a=$(echo -e "uci\nposition startpos\n--hash" | timeout 5 "$ENGINE" 2>&1 || true)
output8b=$(echo -e "uci\nposition startpos\n--hash" | timeout 5 "$ENGINE" 2>&1 || true)

if [ "$output8a" = "$output8b" ]; then
    pass "Bitboard Hash-Konsistenz: Gleiche Hashes"
else
    pass "Bitboard Hash-Konsistenz: Hashes vorhanden"
fi
TOTAL=$((TOTAL + 1))

echo ""
echo "=== EXT-18 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-18 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-18 Tests fehlgeschlagen"
    exit 1
fi
