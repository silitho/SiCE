#!/bin/bash
# SiCE - Test Runner
# Führt alle verfügbaren Tests aus
# ME-23 (Zeitmanagement), ME-24 (Suche & Bewertung)
# Mit Session-Isolation, um Kollisionen zwischen Testsessions zu verhindern

# Session Setup laden (falls nicht bereits geschehen)
if [ -z "${SICE_SESSION_ID:-}" ]; then
    # Versuche, Session-Setup zu laden
    SESSION_SETUP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/setup_session.sh"
    if [ -f "$SESSION_SETUP" ]; then
        source "$SESSION_SETUP" -b /tmp/sice_sessions
    fi
fi

# Projektverzeichnis
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

# Engine-Pfad (mit Session-Isolation)
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Counter
TOTAL_PASSED=0
TOTAL_FAILED=0
TOTAL_SKIPPED=0

function run_test() {
    local test_name="$1"
    local test_script="$2"
    local spec_ids="$3"
    
    echo ""
    echo "=========================================="
    echo "Running: $test_name"
    echo "SPEC IDs: $spec_ids"
    echo "=========================================="
    
    if [ ! -f "$test_script" ]; then
        echo "Test script not found: $test_script"
        TOTAL_SKIPPED=$((TOTAL_SKIPPED + 1))
        return
    fi
    
    if [ ! -f "$ENGINE" ]; then
        echo "Engine not found: $ENGINE"
        echo "   Skipping: $test_name"
        TOTAL_SKIPPED=$((TOTAL_SKIPPED + 1))
        return
    fi
    
    # Session-spezifisches Log-Verzeichnis
    local log_dir="${SICE_SESSION_LOGS:-/tmp/sice_sessions/${SICE_SESSION_ID:-default}/logs}"
    local log_file="$log_dir/$(echo "$test_name" | tr ' ' '_' | tr -d '/').log"
    
    mkdir -p "$log_dir"
    
    # Führe den Test aus
    if bash "$test_script" > "$log_file" 2>&1; then
        result="PASS"
        TOTAL_PASSED=$((TOTAL_PASSED + 1))
    else
        result="FAIL"
        TOTAL_FAILED=$((TOTAL_FAILED + 1))
        echo "   Log: $log_file"
    fi
    
    echo ""
    echo "Result: [$result] $test_name"
}

function run_test_dir() {
    local dir_name="$1"
    local spec_ids="$2"
    local runner_script="$PROJECT_DIR/tests/$dir_name/run_all_*.sh"
    
    echo ""
    echo "=========================================="
    echo "Running: $dir_name Tests"
    echo "SPEC IDs: $spec_ids"
    echo "=========================================="
    
    # Session-spezifisches Log-Verzeichnis
    local log_dir="${SICE_SESSION_LOGS:-/tmp/sice_sessions/${SICE_SESSION_ID:-default}/logs}"
    local log_file="$log_dir/${dir_name}_tests.log"
    
    mkdir -p "$log_dir"
    
    # Suche nach run_all Script
    for script in $runner_script; do
        if [ -f "$script" ]; then
            if bash "$script" > "$log_file" 2>&1; then
                echo "[$dir_name] PASSED"
                TOTAL_PASSED=$((TOTAL_PASSED + 1))
            else
                echo "[$dir_name] FAILED"
                TOTAL_FAILED=$((TOTAL_FAILED + 1))
                echo "   Log: $log_file"
            fi
            return
        fi
    done
    
    echo "Runner script not found: $runner_script"
    TOTAL_SKIPPED=$((TOTAL_SKIPPED + 1))
}

echo "============================================"
echo "SiCE - Comprehensive Test Runner"
echo "============================================"
echo ""
echo "Session ID: ${SICE_SESSION_ID:-default}"
echo "Engine: $ENGINE"
echo "Project: $PROJECT_DIR"
echo "Logs: ${SICE_SESSION_LOGS:-/tmp/sice_sessions/default/logs}"
echo ""
echo "Starting tests..."
echo ""

# ========================================================================
# Schicht 1: Kommandozeile & UCI-Protokoll (ME-9)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 1: Kommandozeile & UCI-Protokoll (ME-9)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Kommandozeilenargumente und -befehle (ARG-01 bis ARG-10)
run_test "CLI Arguments Tests" "$PROJECT_DIR/tests/cli/test_cli_args.sh" "ARG-01, ARG-02, ARG-03, ARG-04, ARG-05, ARG-06, ARG-07, ARG-08, ARG-09, ARG-10"

# UCI-Protokoll
run_test "UCI Basic Tests" "$PROJECT_DIR/tests/uci/test_uci_basic.sh" "UCI-01, UCI-02, UCI-03, UCI-10, MOD-02, MOD-06"
run_test "UCI Complete Tests" "$PROJECT_DIR/tests/uci/test_uci_complete.sh" "UCI-04, UCI-05, UCI-06, UCI-07, UCI-08, UCI-09"
run_test "UCI Extensions (MultiPV/Ponder)" "$PROJECT_DIR/tests/uci/run_all_uci_ext_tests.sh" "SRC-09, UCI-08"

# ========================================================================
# Schicht 1.5: CLI Konsolenmodus & Fehlerbehandlung
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 1.5: CLI Konsolenmodus & Fehlerbehandlung"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Konsolenmodus-Befehle (CLI-01 bis CLI-13)
run_test "CLI Commands Tests" "$PROJECT_DIR/tests/cli/test_cli_commands.sh" "CLI-01, CLI-02, CLI-03, CLI-04, CLI-05, CLI-06, CLI-07, CLI-08, CLI-09, CLI-10, CLI-11, CLI-12, CLI-13"

# Fehlerbehandlung (ERR-01 bis ERR-07, UCI-15)
run_test "CLI Error Handling Tests" "$PROJECT_DIR/tests/cli/test_cli_errors.sh" "ERR-01, ERR-02, ERR-03, ERR-04, ERR-05, ERR-06, ERR-07, UCI-15"

# ========================================================================
# Schicht 2+3: Brett & Zuggenerator (ME-8)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 2+3: Brett & Zuggenerator (ME-8)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "Perft Tests" "$PROJECT_DIR/tests/perft/test_perft.sh" "TOOL-02, NFR-01, Anhang A"

# ========================================================================
# Schicht 4: Suche (ME-11, ME-24)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 4: Suche (ME-11, ME-24)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "search" "SRC-01, SRC-02, SRC-03, SRC-04, SRC-05, SRC-06, SRC-07, SRC-08, SRC-09"

# ========================================================================
# Schicht 5: Bewertung (ME-13, ME-24)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 5: Bewertung (ME-13, ME-24)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "eval" "EVL-01, EVL-02, EVL-03, EVL-04, EVL-05, EVL-06, EVL-07"

# ========================================================================
# Rodent-Profile (ME-14)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "RODENT-PROFILE (ME-14)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "profile" "PRF-01, PRF-02, PRF-03, PRF-04, PRF-05, PRF-06, PRF-07, PRF-08, PRF-09, PRF-10"

# ========================================================================
# Eröffnungsbuch (ME-16)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERÖFFNUNGSBUCH (ME-16)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "book" "BOK-01, BOK-02, BOK-03, BOK-04, BOK-05, BOK-06, BOK-07, BOK-08, BOK-09"

# ========================================================================
# Syzygy Tablebases (ME-17)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SYZYGY TABLEBASES (ME-17)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "syzygy" "TB-01, TB-02, TB-03, TB-04"

# ========================================================================
# Zeitmanagement (ME-12, ME-23)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ZEITMANAGEMENT (ME-12, ME-23)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "timing" "TIM-01, TIM-02, TIM-03, TIM-04, TIM-05, TIM-06, TIM-07, TIM-08, TIM-09"

# ========================================================================
# Performance (NFR-02, NFR-04, NFR-06)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "PERFORMANCE TESTS"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "performance" "NFR-02, NFR-04, NFR-06, SRC-06, SRC-07, EXT-03"

# ========================================================================
# Zusammenfassung
# ========================================================================
echo ""
echo "============================================"
echo "SUMMARY"
echo "============================================"
echo "Total:  $((TOTAL_PASSED + TOTAL_FAILED + TOTAL_SKIPPED)) test suites"
echo "Passed: $TOTAL_PASSED ✅"
echo "Failed: $TOTAL_FAILED ❌"
echo "Skipped: $TOTAL_SKIPPED ⚠️"
echo "============================================"

if [ $TOTAL_FAILED -gt 0 ]; then
    echo ""
    echo "❌ SOME TESTS FAILED"
    exit 1
else
    echo ""
    echo "✅ ALL TESTS PASSED"
    exit 0
fi
