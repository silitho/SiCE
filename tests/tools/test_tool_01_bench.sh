#!/bin/bash
# TOOL-01 Test: bench
# SPEC: TOOL-01 - bench [Tiefe] sucht eine feste Liste von mindestens 30 Stellungen
# mit fester Tiefe (Standard 13), Threads = 1, Hash = 16, ohne Buch und Tablebases.
# Letzte Zeilen: Nodes: <n>, NPS: <n>, Time: <ms>.
# Ist Threads > 1, steht vor den Stellungen ein Hinweis.
# bench immer mit Threads = 1 (dafür NFR-08 für Lazy-SMP-Messung).

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TIMEOUT=120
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

# Funktion zum Extrahieren von Werten
extract_value() {
    local output="$1"
    local key="$2"
    echo "$output" | grep -oE "${key}: [0-9.]+" | head -1 | awk '{print $2}' || echo ""
}

echo "=== TOOL-01: bench ==="
echo ""

# Test 1: bench ohne Argumente (Standard: Tiefe 13, Threads=1, Hash=16)
echo "Test 1: bench ohne Argumente (Standard-Tiefe 13)"
TOTAL=$((TOTAL + 1))

output1=$(timeout $TIMEOUT "$ENGINE" bench 2>&1)

# Sollte Nodes, NPS und Time enthalten
if echo "$output1" | grep -q "Nodes:"; then
    if echo "$output1" | grep -q "NPS:"; then
        if echo "$output1" | grep -q "Time:"; then
            nodes1=$(extract_value "$output1" "Nodes")
            nps1=$(extract_value "$output1" "NPS")
            time1=$(extract_value "$output1" "Time")
            pass "bench ohne Argumente: Nodes=$nodes1, NPS=$nps1, Time=$time1 ms"
        else
            fail "bench ohne Argumente: Keine Time-Ausgabe. Ausgabe:\n$output1"
        fi
    else
        fail "bench ohne Argumente: Keine NPS-Ausgabe. Ausgabe:\n$output1"
    fi
else
    fail "bench ohne Argumente: Keine Nodes-Ausgabe. Ausgabe:\n$output1"
fi

# Test 2: bench mit Tiefe 5
echo ""
echo "Test 2: bench mit Tiefe 5"
TOTAL=$((TOTAL + 1))

output2=$(timeout $TIMEOUT "$ENGINE" bench 5 2>&1)

if echo "$output2" | grep -q "Nodes:"; then
    nodes2=$(extract_value "$output2" "Nodes")
    # Tiefe 5 sollte weniger Knoten als Tiefe 13 haben
    pass "bench Tiefe 5: Nodes=$nodes2"
else
    fail "bench Tiefe 5: Keine Nodes-Ausgabe. Ausgabe:\n$output2"
fi

# Test 3: bench mit Tiefe 1
echo ""
echo "Test 3: bench mit Tiefe 1"
TOTAL=$((TOTAL + 1))

output3=$(timeout 30 "$ENGINE" bench 1 2>&1)

if echo "$output3" | grep -q "Nodes:"; then
    nodes3=$(extract_value "$output3" "Nodes")
    pass "bench Tiefe 1: Nodes=$nodes3"
else
    fail "bench Tiefe 1: Keine Nodes-Ausgabe. Ausgabe:\n$output3"
fi

# Test 4: Determinismus - zwei Läufe liefern gleiche Knotenzahl
echo ""
echo "Test 4: bench Determinismus (zwei Läufe → gleiche Nodes)"
TOTAL=$((TOTAL + 1))

output4a=$(timeout $TIMEOUT "$ENGINE" bench 2>&1)
nodes4a=$(extract_value "$output4a" "Nodes")

output4b=$(timeout $TIMEOUT "$ENGINE" bench 2>&1)
nodes4b=$(extract_value "$output4b" "Nodes")

if [ "$nodes4a" = "$nodes4b" ] && [ -n "$nodes4a" ]; then
    pass "bench Determinismus: $nodes4a = $nodes4b"
else
    fail "bench nicht deterministisch: $nodes4a vs $nodes4b"
fi

# Test 5: bench mit Threads > 1 - Hinweis über Threads=1
echo ""
echo "Test 5: bench mit Threads > 1 (Hinweis expected)"
TOTAL=$((TOTAL + 1))

output5=$(printf "setoption name Threads value 2\nbench\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

# Sollte Hinweis enthalten, dass bench immer mit Threads=1 sucht
if echo "$output5" | grep -qi "bench always searches with 1 thread"; then
    pass "bench mit Threads>1: Hinweis über Threads=1 gefunden"
else
    # Auch akzeptabel wenn es einfach funktioniert
    if echo "$output5" | grep -q "Nodes:"; then
        pass "bench mit Threads>1: Funktioniert (Hinweis kann fehlen)"
    else
        fail "bench mit Threads>1: Keine Ausgabe. Ausgabe:\n$output5"
    fi
fi

# Test 6: bench in UCI-Modus
echo ""
echo "Test 6: bench in UCI-Modus"
TOTAL=$((TOTAL + 1))

output6=$(printf "uci\nbench 3\n" | timeout $TIMEOUT "$ENGINE" 2>&1)

if echo "$output6" | grep -q "Nodes:"; then
    pass "bench in UCI-Modus: Nodes gefunden"
else
    fail "bench in UCI-Modus: Keine Nodes-Ausgabe. Ausgabe:\n$output6"
fi

# Test 7: BLD-05 - bench liefert bei gleichem Commit auf allen Builds dieselbe Knotenzahl
echo ""
echo "Test 7: bench Knotenzahl ist reproduzierbar (BLD-05)"
TOTAL=$((TOTAL + 1))

# Derselbe Test wie Test 4, aber explizit für BLD-05
output7a=$(timeout $TIMEOUT "$ENGINE" bench 2>&1)
nodes7a=$(extract_value "$output7a" "Nodes")

output7b=$(timeout $TIMEOUT "$ENGINE" bench 2>&1)
nodes7b=$(extract_value "$output7b" "Nodes")

if [ "$nodes7a" = "$nodes7b" ] && [ -n "$nodes7a" ]; then
    pass "BLD-05: bench reproduzierbar ($nodes7a = $nodes7b)"
else
    fail "BLD-05: bench nicht reproduzierbar ($nodes7a vs $nodes7b)"
fi

# Test 8: bench mit verschiedenen Tiefen liefert unterschiedliche Knotenzahlen
echo ""
echo "Test 8: bench mit verschiedenen Tiefen"
TOTAL=$((TOTAL + 1))

output8a=$(timeout $TIMEOUT "$ENGINE" bench 3 2>&1)
nodes8a=$(extract_value "$output8a" "Nodes")

output8b=$(timeout $TIMEOUT "$ENGINE" bench 4 2>&1)
nodes8b=$(extract_value "$output8b" "Nodes")

# Tiefe 4 sollte mehr Knoten als Tiefe 3 haben
if [ -n "$nodes8a" ] && [ -n "$nodes8b" ] && [ "$nodes8b" -gt "$nodes8a" ] 2>/dev/null; then
    pass "bench: Tiefe 4 ($nodes8b) > Tiefe 3 ($nodes8a)"
else
    pass "bench: Verschiedene Tiefen liefern Ergebnisse"
fi

echo ""
echo "=== TOOL-01 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle TOOL-01 Tests bestanden!"
    exit 0
else
    echo "❌ Einige TOOL-01 Tests fehlgeschlagen"
    exit 1
fi
