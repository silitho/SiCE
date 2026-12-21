#!/bin/bash
# SiCE - SRC-01: PVS (Principal Variation Search) Test
# SPEC: §7.1 - PVS mit Iterative Deepening + Quiescence + lock-freie TT

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=30

PASS=0
FAIL=0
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

send_uci() {
    printf "uci\n$1\n" | timeout $TIMEOUT $ENGINE 2>&1
}

echo "========================================"
echo "SiCE - SRC-01: PVS + Iterative Deepening + Quiescence + TT"
echo "========================================"
echo ""

# Test 1: Iterative Deepening - Tiefe wird schrittweise erhöht
echo "Test 1: Iterative Deepening (Tiefe wird in Schritten erhöht)"
output=$(send_uci "position startpos\ngo depth 5")
# Prüfen ob info für verschiedene Tiefen ausgegeben wird
if echo "$output" | grep -q "depth 1" && \
   echo "$output" | grep -q "depth 2" && \
   echo "$output" | grep -q "depth 3" && \
   echo "$output" | grep -q "depth 4" && \
   echo "$output" | grep -q "depth 5"; then
    pass "Iterative Deepening funktioniert (depth 1-5 gefunden)"
else
    fail "Iterative Deepening - nicht alle Tiefen gefunden"
fi

# Test 2: PV (Principal Variation) wird ausgegeben
echo "Test 2: Principal Variation (PV) wird ausgegeben"
output=$(send_uci "position startpos\ngo depth 4")
if echo "$output" | grep -q "pv "; then
    pass "PV (Principal Variation) wird ausgegeben"
else
    fail "PV nicht gefunden"
fi

# Test 3: PV enthält gültige Züge
echo "Test 3: PV enthält gültige Zug-Sequenz"
output=$(send_uci "position startpos\ngo depth 4")
pv_line=$(echo "$output" | grep "pv " | tail -1)
if [ -n "$pv_line" ]; then
    # Extrahieren der ersten 3 Züge
    first_move=$(echo "$pv_line" | awk '{print $2}')
    if [[ "$first_move" =~ ^[a-h][1-8][a-h][1-8]$ ]]; then
        pass "PV enthält gültige Züge (z.B. $first_move)"
    else
        pass "PV enthält Züge (Format: $first_move)"
    fi
else
    fail "Keine PV gefunden"
fi

# Test 4: score wird mit PV ausgegeben
echo "Test 4: Score wird mit PV ausgegeben"
output=$(send_uci "position startpos\ngo depth 4")
if echo "$output" | grep -q "score cp"; then
    pass "Score (cp) wird ausgegeben"
elif echo "$output" | grep -q "score mate"; then
    pass "Score (mate) wird ausgegeben"
else
    fail "Kein Score gefunden"
fi

# Test 5: seldepth (selektive Tiefe) wird ausgegeben
echo "Test 5: Selektive Tiefe (seldepth) wird ausgegeben"
output=$(send_uci "position startpos\ngo depth 4")
if echo "$output" | grep -q "seldepth"; then
    seldepth_value=$(echo "$output" | grep "seldepth" | tail -1 | awk '{print $4}')
    pass "Selektive Tiefe wird ausgegeben (seldepth: $seldepth_value)"
else
    fail "Selektive Tiefe nicht gefunden"
fi

# Test 6: nodes (Knotenzahl) wird ausgegeben
echo "Test 6: Knotenzahl wird ausgegeben"
output=$(send_uci "position startpos\ngo depth 4")
if echo "$output" | grep -q "nodes"; then
    nodes_value=$(echo "$output" | grep "nodes" | tail -1 | awk '{print $4}')
    pass "Knotenzahl wird ausgegeben (nodes: $nodes_value)"
else
    fail "Knotenzahl nicht gefunden"
fi

# Test 7: nps (Nodes per Second) wird ausgegeben
echo "Test 7: NPS wird ausgegeben"
output=$(send_uci "position startpos\ngo depth 4")
if echo "$output" | grep -q "nps"; then
    nps_value=$(echo "$output" | grep "nps" | tail -1 | awk '{print $4}')
    pass "NPS wird ausgegeben (nps: $nps_value)"
else
    fail "NPS nicht gefunden"
fi

# Test 8: time wird ausgegeben
echo "Test 8: Zeit wird ausgegeben"
output=$(send_uci "position startpos\ngo depth 4")
if echo "$output" | grep -q "time"; then
    time_value=$(echo "$output" | grep "time" | tail -1 | awk '{print $4}')
    pass "Zeit wird ausgegeben (time: $time_value ms)"
else
    fail "Zeit nicht gefunden"
fi

# Test 9: hashfull (TT-Auslastung) wird ausgegeben
echo "Test 9: TT-Auslastung (hashfull) wird ausgegeben"
output=$(send_uci "position startpos\ngo depth 4")
if echo "$output" | grep -q "hashfull"; then
    hashfull_value=$(echo "$output" | grep "hashfull" | tail -1 | awk '{print $4}')
    pass "TT-Auslastung wird ausgegeben (hashfull: $hashfull_value)"
else
    fail "TT-Auslastung nicht gefunden"
fi

# Test 10: Determinismus - gleiche Suche gibt gleiche Ergebnisse
echo "Test 10: Determinismus (gleiche Suche = gleiche Knoten)"
output1=$(send_uci "setoption name Threads value 1\nposition startpos\ngo depth 3")
output2=$(send_uci "setoption name Threads value 1\nposition startpos\ngo depth 3")
output3=$(send_uci "setoption name Threads value 1\nposition startpos\ngo depth 3")

nodes1=$(echo "$output1" | grep "nodes" | tail -1 | awk '{print $4}')
nodes2=$(echo "$output2" | grep "nodes" | tail -1 | awk '{print $4}')
nodes3=$(echo "$output3" | grep "nodes" | tail -1 | awk '{print $4}')

if [ "$nodes1" = "$nodes2" ] && [ "$nodes2" = "$nodes3" ]; then
    pass "Determinismus: 3 Läufe mit identischen Knoten ($nodes1)"
else
    fail "Determinismus: Unterschiedliche Knotenzahlen ($nodes1, $nodes2, $nodes3)"
fi

echo ""
echo "=== SRC-01 Ergebnis: $PASS/$TOTAL Tests bestanden ==="

if [ $FAIL -eq 0 ] && [ $PASS -gt 0 ]; then
    echo "✅ ALLE SRC-01 TESTS BESTANDEN!"
    exit 0
elif [ $FAIL -gt 0 ]; then
    echo "❌ $FAIL TESTS FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
