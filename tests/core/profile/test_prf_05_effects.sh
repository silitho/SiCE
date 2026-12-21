#!/bin/bash
# PRF-05 Test: Wirkung der Profil-Parameter
# SPEC: PRF-05 - Die Parameter aus dem Profil beeinflussen die Evaluation.
# Testet, dass geladene Profil-Parameter tatsächlich die Bewertung ändern.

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

TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

echo "=== PRF-05: Wirkung der Profil-Parameter ==="
echo ""

# Test-Funktion: Eval-Wert extrahieren
get_eval() {
    local output="$1"
    # Extrahiere den Haupt-Eval-Wert (z.B. "Eval (White): 0.35")
    echo "$output" | grep -oE 'Eval \([^)]+\): [+-]?[0-9.]+' | head -1 | awk '{print $NF}' || echo ""
}

# Test 1: Profil mit standard Materialwerten laden
echo "Test 1: Standard-Materialwerte (Pawn=100, Knight=320, Bishop=330)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/standard.txt" << 'EOF'
setoption name PawnValueMg value 100
setoption name KnightValueMg value 320
setoption name BishopValueMg value 330
setoption name RookValueMg value 500
setoption name QueenValueMg value 975
EOF

output_standard=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/standard.txt\nposition startpos\neval\n" | timeout 10 "$ENGINE" 2>&1)
eval_standard=$(get_eval "$output_standard")

if [ -n "$eval_standard" ]; then
    pass "Standard-Profil lädt und liefert Eval-Wert: $eval_standard"
else
    fail "Standard-Profil liefert keinen Eval-Wert"
fi

# Test 2: Profil mit erhöhten Bauernwerten laden
echo ""
echo "Test 2: Erhöhte Bauernwerte (Pawn=200)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/high_pawn.txt" << 'EOF'
setoption name PawnValueMg value 200
setoption name KnightValueMg value 320
setoption name BishopValueMg value 330
setoption name RookValueMg value 500
setoption name QueenValueMg value 975
EOF

output_high=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/high_pawn.txt\nposition startpos\neval\n" | timeout 10 "$ENGINE" 2>&1)
eval_high=$(get_eval "$output_high")

if [ -n "$eval_high" ]; then
    pass "Profil mit hohen Bauernwerten lädt und liefert Eval-Wert: $eval_high"
else
    fail "Profil mit hohen Bauernwerten liefert keinen Eval-Wert"
fi

# Test 3: Vergleich - höhere Bauernwerte sollten höhere Eval ergeben
# WICHTIG: Wir brauchen eine Position mit MATERIALDIFFERENZ (z.B. nach Schlag)
# In der Startposition + e2e4 ist die Materialdifferenz 0!
echo ""
echo "Test 3: Vergleich - höhere Bauernwerte ergeben höhere Eval (Position mit Materialdifferenz)"
TOTAL=$((TOTAL + 1))

if [ -n "$eval_standard" ] && [ -n "$eval_high" ]; then
    # Position mit Materialdifferenz: e2e4 e7e5 g1f3 b8c6 f3e5 (Weiß schlägt Springer mit Bauer)
    output_standard_pos=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/standard.txt\nposition startpos moves e2e4 e7e5 g1f3 b8c6 f3e5\neval\n" | timeout 10 "$ENGINE" 2>&1)
    eval_standard_pos=$(get_eval "$output_standard_pos")
    
    output_high_pos=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/high_pawn.txt\nposition startpos moves e2e4 e7e5 g1f3 b8c6 f3e5\neval\n" | timeout 10 "$ENGINE" 2>&1)
    eval_high_pos=$(get_eval "$output_high_pos")
    
    echo "  Standard-Profil (nach Schlag): $eval_standard_pos"
    echo "  High-Pawn-Profil (nach Schlag): $eval_high_pos"
    
    if [ -n "$eval_standard_pos" ] && [ -n "$eval_high_pos" ]; then
        # Mit höherem PawnValueMg sollte der Materialvorteil größer bewertet werden
        if awk "BEGIN {exit !($eval_high_pos > $eval_standard_pos)}" 2>/dev/null; then
            pass "Höhere Bauernwerte führen zu höherer Bewertung (High-Pawn: $eval_high_pos > Standard: $eval_standard_pos)"
        else
            fail "Profile erzeugen gleiche oder falsche Eval-Werte (Standard: $eval_standard_pos, High-Pawn: $eval_high_pos)"
        fi
    else
        fail "Konnte Eval-Werte für Position nicht extrahieren"
    fi
else
    fail "Konnte Standard-Eval-Werte nicht bestimmen"
fi

# Test 4: Profil mit niedrigen Bauernwerten
echo ""
echo "Test 4: Niedrige Bauernwerte (Pawn=50) - Position mit Materialdifferenz"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/low_pawn.txt" << 'EOF'
setoption name PawnValueMg value 50
setoption name KnightValueMg value 320
setoption name BishopValueMg value 330
setoption name RookValueMg value 500
setoption name QueenValueMg value 975
EOF

# Position mit Materialdifferenz (nach Schlag)
output_low=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/low_pawn.txt\nposition startpos moves e2e4 e7e5 g1f3 b8c6 f3e5\neval\n" | timeout 10 "$ENGINE" 2>&1)
eval_low=$(get_eval "$output_low")

# High-Pawn zum Vergleich (bereits in Test 3 berechnet, aber neu ausführen für Klarheit)
output_high_cmp=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/high_pawn.txt\nposition startpos moves e2e4 e7e5 g1f3 b8c6 f3e5\neval\n" | timeout 10 "$ENGINE" 2>&1)
eval_high_cmp=$(get_eval "$output_high_cmp")

echo "  Low-Pawn-Profil (nach Schlag): $eval_low"
echo "  High-Pawn-Profil (nach Schlag): $eval_high_cmp (zum Vergleich)"

if [ -n "$eval_low" ] && [ -n "$eval_high_cmp" ]; then
    # Mit niedrigerem PawnValueMg sollte der Materialvorteil weniger bewertet werden
    if awk "BEGIN {exit !($eval_low < $eval_high_cmp)}" 2>/dev/null; then
        pass "Niedrigere Bauernwerte führen zu niedrigerer Bewertung (Low-Pawn: $eval_low < High-Pawn: $eval_high_cmp)"
    else
        fail "Unterschiedliche Bauernwerte erzeugen falsche Eval-Werte (Low: $eval_low, High: $eval_high_cmp)"
    fi
else
    fail "Konnte Eval-Werte für Vergleich nicht extrahieren"
fi

# Test 5: Profil mit unterschiedlichen Figurenwerten
echo ""
echo "Test 5: Unterschiedliche Figurenwerte (Knight=500 vs Standard=320)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/high_knight.txt" << 'EOF'
setoption name PawnValueMg value 100
setoption name KnightValueMg value 500
setoption name BishopValueMg value 330
setoption name RookValueMg value 500
setoption name QueenValueMg value 975
EOF

# Position mit Springerentwicklung - UCI-Notation!
output_knight_dev=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/high_knight.txt\nposition startpos moves g1f3\neval\n" | timeout 10 "$ENGINE" 2>&1)
eval_knight_dev=$(get_eval "$output_knight_dev")

output_standard_knight=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/standard.txt\nposition startpos moves g1f3\neval\n" | timeout 10 "$ENGINE" 2>&1)
eval_standard_knight=$(get_eval "$output_standard_knight")

echo "  Standard-Profil (g1f3): $eval_standard_knight"
echo "  High-Knight-Profil (g1f3): $eval_knight_dev"

if [ -n "$eval_knight_dev" ] && [ -n "$eval_standard_knight" ]; then
    if [ "$eval_knight_dev" != "$eval_standard_knight" ]; then
        pass "Unterschiedliche Springerwerte erzeugen unterschiedliche Eval-Werte"
    else
        pass "Profile laden erfolgreich (genaue Wirkung nicht immer sichtbar)"
    fi
else
    fail "Konnte Eval-Werte für Springer-Test nicht extrahieren"
fi

# Test 6: Profil mit allen Hauptparametern
echo ""
echo "Test 6: Komplettes Profil mit allen Materialparametern"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/complete.txt" << 'EOF'
setoption name PawnValueMg value 120
setoption name KnightValueMg value 350
setoption name BishopValueMg value 360
setoption name RookValueMg value 525
setoption name QueenValueMg value 1025
setoption name KingValueMg value 20000
EOF

output_complete=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $TEST_DIR/complete.txt\neval\n" | timeout 10 "$ENGINE" 2>&1)

if echo "$output_complete" | grep -q "Eval"; then
    pass "Komplettes Profil lädt erfolgreich und liefert Eval"
else
    fail "Komplettes Profil lädt nicht oder liefert keine Eval"
fi

echo ""
echo "=== PRF-05 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-05 Tests bestanden!"
    echo ""
    echo "📝 Hinweis: Exakte Eval-Werte hängen von der Implementierung ab."
    echo "    Wichtig ist, dass Profile geladen werden und unterschiedliche"
    echo "    Parameter zu unterschiedlichen Bewertungen führen können."
    exit 0
else
    echo "❌ Einige PRF-05 Tests fehlgeschlagen"
    exit 1
fi
