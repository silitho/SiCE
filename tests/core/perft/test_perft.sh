#!/bin/bash
# SiCE - Perft Tests
# Testet Zuggenerator und Perft-Funktionalität
# SPEC IDs: TOOL-02, NFR-01, Anhang A

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=30
PASSED=0
FAILED=0
TOTAL=0

function test_perft() {
    local name="$1"
    local fen="$2"
    local expected="$3"
    local depth="$4"
    local spec_id="$5"
    
    TOTAL=$((TOTAL + 1))
    
    if [ ! -f "$ENGINE" ]; then
        echo "⚠️  Engine not found: $ENGINE"
        echo "   Skipping test: $name ($spec_id)"
        return
    fi
    
    # Run perft command
    if [ -n "$fen" ]; then
        output=$(echo -e "perft $depth $fen" | timeout $TIMEOUT "$ENGINE" 2>&1)
    else
        output=$(echo -e "perft $depth" | timeout $TIMEOUT "$ENGINE" 2>&1)
    fi
    
    # Extract nodes count (macOS compatible - no -P flag)
    nodes=$(echo "$output" | grep -oE 'Nodes: [0-9]+' | sed 's/Nodes: //' | head -1)
    
    if [ "$nodes" = "$expected" ]; then
        echo "✅ PASS: $name (d$depth) = $nodes ($spec_id)"
        PASSED=$((PASSED + 1))
    else
        echo "❌ FAIL: $name (d$depth) ($spec_id)"
        echo "   Expected: $expected"
        echo "   Got:      $nodes"
        echo "   Output:   $output"
        FAILED=$((FAILED + 1))
    fi
}

echo "========================================"
echo "SiCE - Perft Tests"
echo "========================================"
echo ""

# A1 - Startstellung
test_perft "A1-Startposition" "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" "20" "1" "A1, NFR-01"
test_perft "A1-Startposition" "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" "400" "2" "A1, NFR-01"
test_perft "A1-Startposition" "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" "8902" "3" "A1, NFR-01"
test_perft "A1-Startposition" "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" "197281" "4" "A1, NFR-01"

# A2
test_perft "A2-Position" "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1" "48" "1" "A2, NFR-01"
test_perft "A2-Position" "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1" "2039" "2" "A2, NFR-01"

# A3
test_perft "A3-Position" "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1" "14" "1" "A3, NFR-01"
test_perft "A3-Position" "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1" "191" "2" "A3, NFR-01"

# A7 - Chess960
test_perft "A7-Chess960" "bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9" "21" "1" "A7, NFR-01"

echo ""
echo "========================================"
echo "Results: $PASSED/$TOTAL passed, $FAILED failed"
echo "========================================"

if [ $FAILED -gt 0 ]; then
    exit 1
fi
exit 0
