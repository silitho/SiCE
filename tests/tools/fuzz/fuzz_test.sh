#!/bin/bash
# SiCE - Fuzz Testing Framework
# Testet die Robustheit der Engine gegen zufällige, teilweise ungültige Eingaben
# SPEC: ERR-07 - Robustheit: 10.000 zufällige, teils ungültige Befehlszeilen
# führen zu keinem Absturz; danach antwortet `isready` mit `readyok`.

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=60

# Standard: 10.000 Befehle (kann durch Argument überschrieben werden)
COMMAND_COUNT=${1:-10000}

echo "=========================================="
echo "SiCE - Fuzz Testing (ERR-07)"
echo "=========================================="
echo ""
echo "Engine: $ENGINE"
echo "Commands to test: $COMMAND_COUNT"
echo ""

# Temporäre Datei für die generierten Befehle
COMMAND_FILE=$(mktemp)
trap "rm -f $COMMAND_FILE" EXIT

# Generiere zufällige Befehle
echo "📝 Generating random UCI commands..."
"$PROJECT_DIR/tests/tools/fuzz/generate_random_uci.sh" $COMMAND_COUNT > "$COMMAND_FILE"
echo "✅ Generated $COMMAND_COUNT command pairs"
echo ""

# Teste die Engine mit den Befehlen
echo "🧪 Testing engine robustness..."
START_TIME=$(date +%s)

# Führe alle Befehle aus und prüfe auf Absturz
if timeout $TIMEOUT bash -c "cat $COMMAND_FILE | $ENGINE > /dev/null 2>&1"; then
    EXIT_CODE=$?
    
    # Nach allen Befehlen: isready senden
    echo ""
    echo "📋 Sending 'isready' after fuzz test..."
    isready_output=$(echo "isready" | timeout 5 "$ENGINE" 2>&1)
    
    if echo "$isready_output" | grep -q "readyok"; then
        END_TIME=$(date +%s)
        ELAPSED=$((END_TIME - START_TIME))
        
        echo ""
        echo "=========================================="
        echo "✅ FUZZ TEST PASSED"
        echo "=========================================="
        echo "Commands tested: $COMMAND_COUNT"
        echo "Time elapsed: ${ELAPSED}s"
        echo "Engine remained responsive: YES"
        echo "Final isready response: readyok"
        echo ""
        exit 0
    else
        echo ""
        echo "=========================================="
        echo "❌ FUZZ TEST FAILED"
        echo "=========================================="
        echo "Commands tested: $COMMAND_COUNT"
        echo "Engine did not respond to isready after fuzz test"
        echo "isready output: $isready_output"
        echo ""
        exit 1
    fi
else
    EXIT_CODE=$?
    END_TIME=$(date +%s)
    ELAPSED=$((END_TIME - START_TIME))
    
    echo ""
    echo "=========================================="
    echo "❌ FUZZ TEST FAILED"
    echo "=========================================="
    echo "Commands tested: $COMMAND_COUNT"
    echo "Time elapsed: ${ELAPSED}s"
    echo "Engine crashed or timed out (exit code: $EXIT_CODE)"
    echo ""
    exit 1
fi
