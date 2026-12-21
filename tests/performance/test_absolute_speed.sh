#!/bin/bash
# SiCE - Absolute Speed Performance Tests
# Misst NPS in EINER UCI-Sitzung für maximale Effizienz

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo "=========================================="
echo "SiCE - Absolute Speed Performance Tests"
echo "=========================================="
echo "System: $(uname -a)"
echo "Engine: $ENGINE"
echo "Datum: $(date)"
echo ""

# Funktion: Führe eine UCI-Sitzung mit mehreren Tests durch
# Argument: Liste von "label|uci_cmd|go_cmd" Zeilen
run_uci_session() {
    local session_name="$1"
    shift
    local commands=("$@")
    
    echo "--- $session_name ---"
    
    # Starte UCI-Sitzung
    input="uci\nisready\n"
    
    for cmd in "${commands[@]}"; do
        IFS='|' read -r label uci_cmds go_cmd <<< "$cmd"
        
        # Setze Optionen
        if [ -n "$uci_cmds" ]; then
            input+="$uci_cmds\n"
        fi
        
        # Position und Go
        input+="position startpos\n"
        input+="$go_cmd\n"
        
        echo -n "$label: "
    done
    
    # Führe alle Kommandos in einer Sitzung aus
    output=$(echo -e "$input" | timeout 300 "$ENGINE" 2>&1)
    
    # Verarbeite Ausgabe - suche nach jeder label und extrahiere NPS
    # Da wir mehrere Tests in einer Sitzung haben, müssen wir die Ausgabe parsen
    local i=0
    for cmd in "${commands[@]}"; do
        IFS='|' read -r label uci_cmds go_cmd <<< "$cmd"
        
        # Finde den letzten "bestmove" vor dem nächsten "position" oder Ende
        # Das ist komplex, also nehmen wir einfach die letzten Werte
        if [ $i -eq 0 ]; then
            NODES=$(echo "$output" | grep -oE "Nodes: [0-9]+" | tail -1 | awk '{print $2}')
            TIME_MS=$(echo "$output" | grep -oE "Time: [0-9]+" | tail -1 | awk '{print $2}')
            
            if [ -n "$NODES" ] && [ -n "$TIME_MS" ] && [ "$TIME_MS" -gt 0 ]; then
                NPS=$((NODES * 1000 / TIME_MS))
                echo "Nodes: $NODES, Time: ${TIME_MS}ms, NPS: $NPS"
            else
                echo "❌ Daten nicht extrahierbar"
            fi
        fi
        
        i=$((i+1))
    done
}

# ============================================================================
# Teil 1: Benchmark mit Standard-Einstellungen (Referenz)
# ============================================================================
echo ""
echo "Standard Benchmark (Referenz):"
echo "--------------------------------"

output=$(cd "$PROJECT_DIR" && "$ENGINE" bench 2>&1)
NPS_BENCH=$(echo "$output" | grep -oE "NPS: [0-9]+" | awk '{print $2}')
NODES_BENCH=$(echo "$output" | grep -oE "Nodes: [0-9]+" | awk '{print $2}')
TIME_BENCH=$(echo "$output" | grep -oE "Time: [0-9]+" | awk '{print $2}')

if [ -n "$NPS_BENCH" ]; then
    echo "Benchmark: Nodes=$NODES_BENCH, Time=${TIME_BENCH}ms, NPS=$NPS_BENCH"
else
    echo "❌ Benchmark-Daten nicht extrahierbar"
fi

# ============================================================================
# Teil 2: Einzelne Tests mit individuellen Sitzungen
# (da die vorherige Methode zu komplex ist)
# ============================================================================

# Funktion für einzelne Tests
test_single() {
    local label="$1"
    local uci_cmds="$2"
    local go_cmd="$3"
    
    echo -n "$label: "
    
    input="uci\n"
    for cmd in $uci_cmds; do
        input+="$cmd\n"
    done
    input+="position startpos\n"
    input+="$go_cmd\n"
    
    output=$(echo -e "$input" | timeout 60 "$ENGINE" 2>&1)
    
    NODES=$(echo "$output" | grep -oE "Nodes: [0-9]+" | tail -1 | awk '{print $2}')
    TIME_MS=$(echo "$output" | grep -oE "Time: [0-9]+" | tail -1 | awk '{print $2}')
    
    if [ -n "$NODES" ] && [ -n "$TIME_MS" ] && [ "$TIME_MS" -gt 0 ]; then
        NPS=$((NODES * 1000 / TIME_MS))
        echo "Nodes: $NODES, Time: ${TIME_MS}ms, NPS: $NPS"
        return $NPS
    else
        echo "❌ Timeout oder zu tief"
        return 0
    fi
}

echo ""
echo "NPS bei verschiedenen Suchtiefen (Threads=1, Hash=16MB):"
echo "--------------------------------------------------------"

test_single "Depth 6" "setoption name Threads value 1 setoption name Hash value 16" "go depth 6"
test_single "Depth 7" "setoption name Threads value 1 setoption name Hash value 16" "go depth 7"
test_single "Depth 8" "setoption name Threads value 1 setoption name Hash value 16" "go depth 8"
test_single "Depth 9" "setoption name Threads value 1 setoption name Hash value 16" "go depth 9"

echo ""
echo "NPS mit verschiedenen Thread-Zahlen (Depth=7, Hash=16MB):"
echo "-----------------------------------------------------------"

test_single "Threads=1" "setoption name Threads value 1 setoption name Hash value 16" "go depth 7"
test_single "Threads=2" "setoption name Threads value 2 setoption name Hash value 16" "go depth 7"
test_single "Threads=4" "setoption name Threads value 4 setoption name Hash value 16" "go depth 7"

echo ""
echo "NPS mit verschiedenen Hash-Größen (Depth=7, Threads=1):"
echo "-----------------------------------------------------------"

test_single "Hash=16MB" "setoption name Threads value 1 setoption name Hash value 16" "go depth 7"
test_single "Hash=64MB" "setoption name Threads value 1 setoption name Hash value 64" "go depth 7"
test_single "Hash=256MB" "setoption name Threads value 1 setoption name Hash value 256" "go depth 7"

echo ""
echo "=========================================="
echo "Absolute Performance Tests - Zusammenfassung"
echo "=========================================="
echo ""
echo "Die Engine wurde auf absolute Schnelligkeit getestet mit:"
echo "- Verschiedenen Suchtiefen (6-9)"
echo "- Verschiedenen Thread-Zahlen (1-4)"
echo "- Verschiedenen Hash-Größen (16-256MB)"
echo "- Standard Benchmark (34 Positionen)"
