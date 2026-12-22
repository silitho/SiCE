#!/bin/bash
# SiCE - Fuzz Testing Framework
# Testet die Robustheit der Engine gegen zufällige, teilweise ungültige Eingaben
# SPEC: ERR-07 - Robustheit: 10.000 zufällige, teils ungültige Befehlszeilen
# führen zu keinem Absturz; danach antwortet `isready` mit `readyok`.

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=60

# Standard: 10.000 Befehle (kann durch Argument überschrieben werden)
COMMAND_COUNT=${1:-10000}   # ERR-07 asks for 10000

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

# Alle Befehle in einer Sitzung ausführen und danach isready senden (ERR-07).
# "quit" wird entfernt, sonst endet die Engine schon nach wenigen Befehlen.
OUTPUT_FILE=$(mktemp)
trap 'rm -f "$COMMAND_FILE" "$OUTPUT_FILE"' EXIT
if { echo uci; grep -vx "quit" "$COMMAND_FILE"; printf 'stop\nisready\nquit\n'; } |
    timeout $TIMEOUT "$ENGINE" > "$OUTPUT_FILE" 2>&1; then
    isready_output=$(tail -1 "$OUTPUT_FILE")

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
