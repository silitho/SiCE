#!/bin/bash
# Runner für alle ARG-Tests (ARG-01 bis ARG-10)
# Dieser Script führt alle Kommandozeilen-Parameter-Tests aus

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
CLI_DIR="$PROJECT_DIR/tests/core/cli"
PASS=0
FAIL=0
TOTAL=0
START_TIME=$(date +%s)

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

# Sicherheitsprüfung: Engine existiert
ENGINE="$PROJECT_DIR/build/sice"
if [ ! -f "$ENGINE" ]; then
    echo "❌ ERROR: Engine nicht gefunden: $ENGINE"
    echo "Bitte zuerst den Build ausführen: cmake -B build && cmake --build build"
    exit 1
fi

echo "============================================"
echo "  ARG-Tests (Kommandozeilenparameter)"
echo "============================================"
echo ""

# Liste aller ARG-Testskripte
ARG_TESTS=(
    "test_arg_01_help.sh"
    "test_arg_02_version.sh"
    "test_arg_03_hash.sh"
    "test_arg_04_threads.sh"
    "test_arg_05_profile.sh"
    "test_arg_06_book.sh"
    "test_arg_07_syzygy.sh"
    "test_arg_08_invalid.sh"
    "test_arg_09_commands.sh"
    "test_arg_10_errors.sh"
)

# ARG-Tests ausführen
for test_file in "${ARG_TESTS[@]}"; do
    test_path="$CLI_DIR/$test_file"
    test_name=$(basename "$test_file" .sh)
    
    if [ -f "$test_path" ]; then
        echo "--- $test_name ---"
        
        # Führe den Test aus
        if bash "$test_path"; then
            pass "$test_name"
        else
            fail "$test_name"
        fi
        
        TOTAL=$((TOTAL + 1))
        echo ""
    else
        echo "⚠️  WARNING: Testskript nicht gefunden: $test_path"
        echo ""
    fi
done

# Zusammenfassung
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo "============================================"
echo "  ARG-Tests Zusammenfassung"
echo "============================================"
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"
echo "Dauer: ${DURATION}s"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle ARG-Tests bestanden!"
    exit 0
else
    echo "❌ Einige ARG-Tests fehlgeschlagen"
    exit 1
fi
