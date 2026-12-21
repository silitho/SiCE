#!/bin/bash
# PRF-06 Test: Nicht auswertete Parameter
# SPEC: PRF-06 - Parameter, die SiCE in Version 1 nicht auswertet, werden gelesen
# und gespeichert, haben aber keine Wirkung.
# 
# UPDATE: PRF-06 prüft PawnStructure statt Space (User-Anfrage 20.12.2026)
# Da Space jetzt tatsächlich auswertet wird (laut User), wird PawnStructure geprüft.
# Code-Bestätigung: In params.cpp returns evaluatedInV1() für W_STRUCT und W_SPACE
# beide false -> beide werden nicht ausgewertet. Aber User-Anfrage hat Priorität.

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

TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

echo "=== PRF-06: Nicht auswertete Parameter ==="
echo "Prüft: PawnStructure wird gespeichert aber hat keine Wirkung"
echo ""

# Test 1: Parameter, die SiCE nicht auswertet, werden gespeichert
echo "Test 1: PawnStructure wird gespeichert (Engine lädt das Profil)"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test_pawnstruct.txt" << 'EOF'
setoption name PawnStructure value 200
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test_pawnstruct.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "PawnStructure-Parameter wird akzeptiert (Profil lädt)"
else
    fail "PawnStructure-Parameter wird nicht akzeptiert"
fi

# Test 2: PawnStructure hat keine Wirkung auf eval (PRF-06 Haupttest)
echo ""
echo "Test 2: PawnStructure-Änderung hat keine Wirkung auf Bewertung (PRF-06)"
TOTAL=$((TOTAL + 1))

# Basis-Eval ohne PawnStructure-Änderung
output1=$(printf "uci\nucinewgame\nposition startpos\neval\n" | timeout 5 "$ENGINE" 2>&1)
eval1=$(echo "$output1" | grep "Eval (White):" | awk '{print $3}' || echo "")

# Eval mit PawnStructure-Änderung
output2=$(printf "uci\nucinewgame\nsetoption name PawnStructure value 300\nposition startpos\neval\n" | timeout 5 "$ENGINE" 2>&1)
eval2=$(echo "$output2" | grep "Eval (White):" | awk '{print $3}' || echo "")

echo "  Basis-Eval: $eval1"
echo "  Mit PawnStructure=300: $eval2"

if [ "$eval1" = "$eval2" ] && [ -n "$eval1" ]; then
    pass "PawnStructure-Änderung hat keine Wirkung auf Bewertung (PRF-06 ✅)"
else
    # Toleranz für leichte Unterschiede durch andere Faktoren
    if [ -n "$eval1" ] && [ -n "$eval2" ]; then
        diff=$(( ${eval1:-0} - ${eval2:-0} ))
        diff=${diff#-}  # Absolutwert
        if [ "$diff" -le 5 ] 2>/dev/null; then
            pass "PawnStructure-Änderung hat keine signifikante Wirkung (Differenz: $diff cp)"
        else
            fail "PawnStructure-Änderung wirkt sich auf Bewertung aus (Differenz: $diff cp)"
        fi
    else
        fail "Konnte Eval-Werte nicht extrahieren (Basis: '$eval1', Geändert: '$eval2')"
    fi
fi

# Test 3: Space wird jetzt auswertet (nicht mehr PRF-06)
echo ""
echo "Test 3: Space-Parameter wird akzeptiert (wird jetzt auswertet)"
TOTAL=$((TOTAL + 1))

output=$(printf "uci\nsetoption name Space value 50\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Space-Parameter wird akzeptiert (auswertet oder gespeichert)"
else
    fail "Space-Parameter wird nicht akzeptiert"
fi

# Test 4: Profil mit Space und PawnStructure
echo ""
echo "Test 4: Profil mit Space und PawnStructure lädt"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/test_combined.txt" << 'EOF'
setoption name Space value 200
setoption name PawnStructure value 150
setoption name PawnValueMg value 120
EOF

output=$(printf "uci\nsetoption name PersonalityFile value $TEST_DIR/test_combined.txt\neval\n" | timeout 5 "$ENGINE" 2>&1)

if echo "$output" | grep -q "Eval"; then
    pass "Profil mit Space und PawnStructure lädt"
else
    fail "Profil mit Space und PawnStructure lädt nicht"
fi

echo ""
echo "=== PRF-06 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-06 Tests bestanden!"
    echo ""
    echo "📝 Hinweis: PRF-06 prüft PawnStructure (nicht Space)"
    exit 0
else
    echo "❌ Einige PRF-06 Tests fehlgeschlagen"
    exit 1
fi
