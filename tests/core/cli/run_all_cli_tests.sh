#!/bin/bash
# SiCE - Run All CLI Tests
# Führt alle CLI-spezifischen Tests aus

# Bestimme Projektverzeichnis: 1. Argument, 2. Umgebungsvariable, 3. relativ zum Skript
if [[ $# -gt 0 ]]; then
    PROJECT_DIR="$1"
elif [[ -n "$SICE_PROJECT_DIR" ]]; then
    PROJECT_DIR="$SICE_PROJECT_DIR"
else
    # Versuche relativ zum Skript (normaler Fall)
    PROJECT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." 2>/dev/null && pwd)
    # Falls das nicht funktioniert, verwende den aktuellen Pfad
    if [[ -z "$PROJECT_DIR" || ! -d "$PROJECT_DIR" ]]; then
        PROJECT_DIR=$(pwd)
    fi
fi
# Bestimme Engine-Pfad
ENGINE="$PROJECT_DIR/build/sice"

# Falls Engine nicht existiert, versuche alternative Pfade
if [[ ! -f "$ENGINE" ]]; then
    # Versuche im aktuellen Verzeichnis
    if [[ -f "./build/sice" ]]; then
        ENGINE="./build/sice"
    fi
fi
TOTAL_PASSED=0
TOTAL_FAILED=0
TOTAL_SKIPPED=0

echo "=============================================="
echo "SiCE - CLI Tests Runner"
echo "=============================================="
echo "Engine: $ENGINE"
echo "Project: $PROJECT_DIR"
echo ""

if [[ ! -f "$ENGINE" ]]; then
    echo "❌ Engine not found: $ENGINE"
    echo "Please build the engine first: cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release"
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI Arguments Tests (ARG-01 to ARG-10)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Neue ARG-Tests (ARG-01 bis ARG-10) mit individuellen Skripten
if [[ -f "$PROJECT_DIR/tests/core/cli/run_all_arg_tests.sh" ]]; then
    if SICE_PROJECT_DIR="$PROJECT_DIR" bash "$PROJECT_DIR/tests/core/cli/run_all_arg_tests.sh"; then
        echo "✅ ARG Tests (ARG-01 to ARG-10): PASSED"
        TOTAL_PASSED=$((TOTAL_PASSED + 1))
    else
        echo "❌ ARG Tests (ARG-01 to ARG-10): FAILED"
        TOTAL_FAILED=$((TOTAL_FAILED + 1))
    fi
else
    echo "⚠️  ARG Tests: SKIPPED (run_all_arg_tests.sh not found)"
    TOTAL_SKIPPED=$((TOTAL_SKIPPED + 1))
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI Commands Tests (CLI-01 to CLI-13)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ -f "$PROJECT_DIR/tests/core/cli/test_cli_commands_simple.sh" ]]; then
    if SICE_PROJECT_DIR="$PROJECT_DIR" bash "$PROJECT_DIR/tests/core/cli/test_cli_commands_simple.sh"; then
        echo "✅ CLI Commands Tests: PASSED"
        TOTAL_PASSED=$((TOTAL_PASSED + 1))
    else
        echo "❌ CLI Commands Tests: FAILED"
        TOTAL_FAILED=$((TOTAL_FAILED + 1))
    fi
else
    echo "⚠️  CLI Commands Tests: SKIPPED (test file not found)"
    TOTAL_SKIPPED=$((TOTAL_SKIPPED + 1))
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Error Handling Tests (ERR-01 to ERR-07)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Neue ERR-Tests (ERR-01 bis ERR-07) mit individuellen Skripten
if [[ -f "$PROJECT_DIR/tests/core/cli/run_all_err_tests.sh" ]]; then
    if SICE_PROJECT_DIR="$PROJECT_DIR" bash "$PROJECT_DIR/tests/core/cli/run_all_err_tests.sh"; then
        echo "✅ ERR Tests (ERR-01 to ERR-07): PASSED"
        TOTAL_PASSED=$((TOTAL_PASSED + 1))
    else
        echo "❌ ERR Tests (ERR-01 to ERR-07): FAILED"
        TOTAL_FAILED=$((TOTAL_FAILED + 1))
    fi
else
    echo "⚠️  ERR Tests: SKIPPED (run_all_err_tests.sh not found)"
    TOTAL_SKIPPED=$((TOTAL_SKIPPED + 1))
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI Error Handling Tests (Legacy)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ -f "$PROJECT_DIR/tests/core/cli/test_cli_errors.sh" ]]; then
    if SICE_PROJECT_DIR="$PROJECT_DIR" bash "$PROJECT_DIR/tests/core/cli/test_cli_errors.sh"; then
        echo "✅ CLI Error Handling Tests: PASSED"
        TOTAL_PASSED=$((TOTAL_PASSED + 1))
    else
        echo "❌ CLI Error Handling Tests: FAILED"
        TOTAL_FAILED=$((TOTAL_FAILED + 1))
    fi
else
    echo "⚠️  CLI Error Handling Tests: SKIPPED (test file not found)"
    TOTAL_SKIPPED=$((TOTAL_SKIPPED + 1))
fi

echo ""
echo "=============================================="
echo "SUMMARY"
echo "=============================================="
echo "Total:  $((TOTAL_PASSED + TOTAL_FAILED + TOTAL_SKIPPED)) test suites"
echo "Passed: $TOTAL_PASSED ✅"
echo "Failed: $TOTAL_FAILED ❌"
echo "Skipped: $TOTAL_SKIPPED ⚠️"
echo "=============================================="

if [[ $TOTAL_FAILED -gt 0 ]]; then
    echo ""
    echo "❌ SOME TESTS FAILED"
    exit 1
else
    echo ""
    echo "✅ ALL TESTS PASSED"
    exit 0
fi
