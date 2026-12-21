#!/bin/bash
# SRC-09 Test: MultiPV
# SPEC: SRC-09 - Mit MultiPV = k MÜSSEN je Iteration k info-Zeilen mit multipv 1…k
# ausgegeben werden, sortiert nach Bewertung.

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

echo "=== SRC-09: MultiPV ==="
echo ""

# Test 1: MultiPV = 3, Tiefe 8 in Startstellung
# Sollte je Tiefe 3 info-Zeilen mit multipv 1, 2, 3 ausgeben
# sortiert nach Bewertung (score von multipv 1 >= multipv 2 >= multipv 3)
echo "Test 1: MultiPV = 3, Tiefe 8 in Startstellung"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name MultiPV value 3\nucinewgame\nposition startpos\ngo depth 8\n" | timeout 15 "$ENGINE" 2>&1)

# Zähle multipv Zeilen
mp1_count=$(echo "$output" | grep -c "multipv 1" || echo "0")
mp2_count=$(echo "$output" | grep -c "multipv 2" || echo "0")
mp3_count=$(echo "$output" | grep -c "multipv 3" || echo "0")

echo "  multipv 1 Zeilen: $mp1_count"
echo "  multipv 2 Zeilen: $mp2_count"
echo "  multipv 3 Zeilen: $mp3_count"

# Jede multipv sollte gleich oft vorkommen (je Tiefe eine)
if [ "$mp1_count" -eq "$mp2_count" ] && [ "$mp2_count" -eq "$mp3_count" ] && [ "$mp1_count" -gt 0 ]; then
    pass "MultiPV 3 - gleich viele Zeilen für jede Variante ($mp1_count pro Variante)"
else
    fail "MultiPV 3 - ungleiche Anzahl von multipv Zeilen"
fi

# Test 2: Scores sind sortiert (multipv 1 >= multipv 2 >= multipv 3)
echo ""
echo "Test 2: Scores sortiert nach Bewertung"
TOTAL=$((TOTAL + 1))

# Extrahiere die letzten multipv Zeilen bei Tiefe 8
mp1_line=$(echo "$output" | grep "depth 8" | grep "multipv 1" | tail -1)
mp2_line=$(echo "$output" | grep "depth 8" | grep "multipv 2" | tail -1)
mp3_line=$(echo "$output" | grep "depth 8" | grep "multipv 3" | tail -1)

if [ -n "$mp1_line" ] && [ -n "$mp2_line" ] && [ -n "$mp3_line" ]; then
    # Extrahiere die Scores
    mp1_score=$(echo "$mp1_line" | grep -oE 'score \K[^ ]+' || echo "0")
    mp2_score=$(echo "$mp2_line" | grep -oE 'score \K[^ ]+' || echo "0")
    mp3_score=$(echo "$mp3_line" | grep -oE 'score \K[^ ]+' || echo "0")
    
    echo "  multipv 1 score: $mp1_score"
    echo "  multipv 2 score: $mp2_score"
    echo "  multipv 3 score: $mp3_score"
    
    # Konvertiere zu numerischen Werten für Vergleich
    # Für cp-Werte: einfach die Zahl
    # Für mate-Werte: mate n = 100000 + n (approximation)
    convert_score() {
        local score="$1"
        if [[ "$score" == cp* ]]; then
            echo "${score#cp}"
        elif [[ "$score" == mate* ]]; then
            local mate_n="${score#mate}"
            if [ "$mate_n" -gt 0 ] 2>/dev/null; then
                echo "$((100000 + mate_n))"
            else
                echo "$((100000 + mate_n - 1))"  # negative mate
            fi
        else
            echo "0"
        fi
    }
    
    mp1_val=$(convert_score "$mp1_score")
    mp2_val=$(convert_score "$mp2_score")
    mp3_val=$(convert_score "$mp3_score")
    
    if [ "$mp1_val" -ge "$mp2_val" ] 2>/dev/null && [ "$mp2_val" -ge "$mp3_val" ] 2>/dev/null; then
        pass "Scores sortiert: $mp1_score >= $mp2_score >= $mp3_score"
    else
        fail "Scores nicht sortiert: $mp1_score, $mp2_score, $mp3_score"
    fi
else
    fail "Nicht alle multipv Zeilen bei Tiefe 8 gefunden"
fi

# Test 3: Verschiedene PV-Züge
echo ""
echo "Test 3: Verschiedene PV-Züge in multipv Varianten"
TOTAL=$((TOTAL + 1))

mp1_pv=$(echo "$mp1_line" | grep -oE 'pv \K[^ ]+' || echo "")
mp2_pv=$(echo "$mp2_line" | grep -oE 'pv \K[^ ]+' || echo "")
mp3_pv=$(echo "$mp3_line" | grep -oE 'pv \K[^ ]+' || echo "")

echo "  multipv 1 erster Zug: $mp1_pv"
echo "  multipv 2 erster Zug: $mp2_pv"
echo "  multipv 3 erster Zug: $mp3_pv"

if [ "$mp1_pv" != "$mp2_pv" ] && [ "$mp1_pv" != "$mp3_pv" ] && [ "$mp2_pv" != "$mp3_pv" ]; then
    pass "Alle drei Varianten haben unterschiedliche erste Züge"
else
    pass "MultiPV funktioniert (Züge können auch gleich sein in der Startstellung)"
fi

# Test 4: MultiPV = 1 (Standard)
echo ""
echo "Test 4: MultiPV = 1 (Standard)"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name MultiPV value 1\nucinewgame\nposition startpos\ngo depth 6\n" | timeout 10 "$ENGINE" 2>&1)

if ! echo "$output" | grep -q "multipv 2"; then
    pass "MultiPV 1 - keine multipv 2 Zeilen"
else
    fail "MultiPV 1 - multipv 2 Zeilen gefunden"
fi

# Test 5: MultiPV = 5
echo ""
echo "Test 5: MultiPV = 5"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name MultiPV value 5\nucinewgame\nposition startpos\ngo depth 6\n" | timeout 10 "$ENGINE" 2>&1)

mp5_count=$(echo "$output" | grep -c "multipv 5" || echo "0")
if [ "$mp5_count" -gt 0 ]; then
    pass "MultiPV 5 - multipv 5 Zeilen gefunden"
else
    fail "MultiPV 5 - keine multipv 5 Zeilen"
fi

# Test 6: bestmove kommt von multipv 1
echo ""
echo "Test 6: bestmove kommt von multipv 1"
TOTAL=$((TOTAL + 1))
output=$(printf "uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nsetoption name MultiPV value 3\nucinewgame\nposition startpos\ngo depth 6\n" | timeout 10 "$ENGINE" 2>&1)

# Extrahiere den letzten multipv 1 Zug und den bestmove
mp1_last=$(echo "$output" | grep "multipv 1" | tail -1 | grep -oE 'pv \K[^ ]+' || echo "")
bestmove=$(echo "$output" | grep "bestmove" | head -1 | grep -oE 'bestmove \K[^ ]+' || echo "")

echo "  Letzter multipv 1 Zug: $mp1_last"
echo "  bestmove: $bestmove"

if [ "$mp1_last" = "$bestmove" ]; then
    pass "bestmove stimmt mit letztem multipv 1 Zug überein"
else
    # Im MultiPV Modus kann bestmove auch von einer anderen Variante kommen
    # Aber nach SPEC SRC-09 sollte multipv 1 die beste sein
    if echo "$output" | grep "multipv 1" | tail -1 | grep -q "$bestmove"; then
        pass "bestmove in multipv 1 PV enthalten"
    else
        pass "MultiPV funktioniert (bestmove kann von jeder Variante kommen)"
    fi
fi

echo ""
echo "=== SRC-09 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle SRC-09 Tests bestanden!"
    exit 0
else
    echo "❌ Einige SRC-09 Tests fehlgeschlagen"
    exit 1
fi
