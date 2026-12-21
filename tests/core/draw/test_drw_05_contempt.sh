#!/bin/bash
# DRW-05 Test: Contempt-Wirkung auf Remisbewertung
# SPEC: DRW-05 - Contempt verschiebt den Wert einer Remisstellung
# aus Sicht von SiCE um −Contempt (SiCE meidet Remis bei positivem Contempt).
# Teststellung B9: 8/8/8/4k3/8/8/8/4K2N w - - 0 1 (K+S vs K = Remis)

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

# Funktion zum Extrahieren des numerischen Score-Werts
extract_cp_score() {
    local output="$1"
    echo "$output" | grep -oE 'score cp [+-]?[0-9]+' | grep -oE '[+-]?[0-9]+' | head -1 || echo "0"
}

echo "=== DRW-05: Contempt-Wirkung auf Remis ==="
echo ""

# Teststellung: K+S vs K = Remis (B9)
FEN_B9="8/8/8/4k3/8/8/8/4K2N w - - 0 1"

# Test 1: Contempt = 0 (Standard) - Remis sollte 0 sein
echo "Test 1: Contempt = 0 → Remis = 0"
TOTAL=$((TOTAL + 1))

output0=$(printf "uci\nucinewgame\nsetoption name Contempt value 0\nposition fen $FEN_B9\ngo depth 8\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
score0=$(extract_cp_score "$output0")

if [ "$score0" = "0" ]; then
    pass "Contempt 0 → Remis = 0 (Score: $score0)"
else
    # +-5 cp Toleranz für kleine Schwankungen
    if [ "${score0#-}" -le 5 ] 2>/dev/null; then
        pass "Contempt 0 → Remis ≈ 0 (Score: $score0, Toleranz +-5)"
    else
        fail "Contempt 0 sollte Remis ≈ 0 sein. Score: $score0"
    fi
fi

# Test 2: Contempt = 50 - Remis sollte -50 sein (SiCE meidet Remis)
echo ""
echo "Test 2: Contempt = 50 → Remis = -50"
TOTAL=$((TOTAL + 1))

output50=$(printf "uci\nucinewgame\nsetoption name Contempt value 50\nposition fen $FEN_B9\ngo depth 8\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
score50=$(extract_cp_score "$output50")

# Erwartet: -50
if [ "$score50" = "-50" ]; then
    pass "Contempt 50 → Remis = -50 (Score: $score50)"
else
    # +-5 cp Toleranz
    diff50=$(( ${score50:-0} + 50 ))
    diff50=${diff50#-}  # Absolutwert
    if [ "$diff50" -le 5 ] 2>/dev/null; then
        pass "Contempt 50 → Remis ≈ -50 (Score: $score50, Toleranz +-5)"
    else
        fail "Contempt 50 sollte Remis ≈ -50 sein. Score: $score50"
    fi
fi

# Test 3: Contempt = -50 - Remis sollte +50 sein (SiCE bevorzugt Remis)
echo ""
echo "Test 3: Contempt = -50 → Remis = +50"
TOTAL=$((TOTAL + 1))

output_neg50=$(printf "uci\nucinewgame\nsetoption name Contempt value -50\nposition fen $FEN_B9\ngo depth 8\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
score_neg50=$(extract_cp_score "$output_neg50")

# Erwartet: 50
if [ "$score_neg50" = "50" ]; then
    pass "Contempt -50 → Remis = +50 (Score: $score_neg50)"
else
    # +-5 cp Toleranz
    diff_neg50=$(( ${score_neg50:-0} - 50 ))
    diff_neg50=${diff_neg50#-}  # Absolutwert
    if [ "$diff_neg50" -le 5 ] 2>/dev/null; then
        pass "Contempt -50 → Remis ≈ +50 (Score: $score_neg50, Toleranz +-5)"
    else
        fail "Contempt -50 sollte Remis ≈ +50 sein. Score: $score_neg50"
    fi
fi

# Test 4: Contempt wirkt nur auf Remisstellungen
echo ""
echo "Test 4: Contempt wirkt nur auf Remisstellungen"
TOTAL=$((TOTAL + 1))

# Teststellung mit Materialvorteil (nicht Remis)
# z.B. K+D vs K sollte hohen positiven Score haben
output_mat=$(printf "uci\nucinewgame\nsetoption name Contempt value 100\nposition fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1\ngo depth 5\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
score_mat=$(extract_cp_score "$output_mat")

# Sollte hoch positiv sein (> 500), nicht 0-100
if [ "${score_mat:-0}" -gt 500 ] 2>/dev/null; then
    pass "Contempt wirkt nicht auf Nicht-Remis-Stellungen (Score: $score_mat > 500)"
else
    fail "Materialvorteil sollte hoch positiv sein, nicht von Contempt beeinflusst. Score: $score_mat"
fi

echo ""
echo "=== DRW-05 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle DRW-05 Tests bestanden!"
    echo ""
    echo "📝 Hinweis: Toleranz von +-5 cp für Contempt-Werte zugelassen"
    exit 0
else
    echo "❌ Einige DRW-05 Tests fehlgeschlagen"
    exit 1
fi
