#!/bin/bash
# SiCE - Test Runner
# Führt alle verfügbaren Tests aus
# ME-23 (Zeitmanagement), ME-24 (Suche & Bewertung)
# Mit Session-Isolation, um Kollisionen zwischen Testsessions zu verhindern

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
    # Ersetze Slashes durch Unterstriche für den Log-Dateinamen
    local log_file="$log_dir/$(echo "$dir_name" | tr '/' '_')_tests.log"
    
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
run_test_dir "core/cli" "ARG-01, ARG-02, ARG-03, ARG-04, ARG-05, ARG-06, ARG-07, ARG-08, ARG-09, ARG-10"

# UCI-Protokoll
run_test "UCI Basic Tests" "$PROJECT_DIR/tests/core/uci/test_uci_basic.sh" "UCI-01, UCI-02, UCI-03, UCI-10, MOD-02, MOD-06"
run_test "UCI Complete Tests" "$PROJECT_DIR/tests/core/uci/test_uci_complete.sh" "UCI-04, UCI-05, UCI-06, UCI-07, UCI-08, UCI-09"
run_test "UCI Extensions (MultiPV/Ponder)" "$PROJECT_DIR/tests/core/uci/run_all_uci_ext_tests.sh" "SRC-09, UCI-08"
run_test "UCI-14 & UCI-15 Tests" "$PROJECT_DIR/tests/core/uci/run_all_uci_14_15_tests.sh" "UCI-14, UCI-15"

# ========================================================================
# Schicht 1.5: CLI Konsolenmodus & Fehlerbehandlung
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 1.5: CLI Konsolenmodus & Fehlerbehandlung"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Konsolenmodus-Befehle und Fehlerbehandlung sind jetzt in run_test_dir "core/cli" integriert
# (CLI-01 bis CLI-13, ERR-01 bis ERR-07, UCI-15, ARG-01 bis ARG-10)

# ========================================================================
# XBoard/CECP (EXT-23)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "XBOARD/CECP (EXT-23)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/xboard" "EXT-23"

# ========================================================================
# Schicht 2+3: Brett & Zuggenerator (ME-8)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 2+3: Brett & Zuggenerator (ME-8)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "Perft Tests" "$PROJECT_DIR/tests/core/perft/test_perft.sh" "TOOL-02, NFR-01, Anhang A"

# ========================================================================
# Schicht 4: Suche (ME-11, ME-24)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 4: Suche (ME-11, ME-24)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "core/search" "SRC-01, SRC-02, SRC-03, SRC-04, SRC-05, SRC-06, SRC-07, SRC-08, SRC-09"

# ========================================================================
# Schicht 5: Bewertung (ME-13, ME-24)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SCHICHT 5: Bewertung (ME-13, ME-24)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "core/eval" "EVL-01, EVL-02, EVL-03, EVL-04, EVL-05, EVL-06, EVL-07"

# ========================================================================
# Rodent-Profile (ME-14)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "RODENT-PROFILE (ME-14)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "core/profile" "PRF-01, PRF-02, PRF-03, PRF-04, PRF-05, PRF-06, PRF-07, PRF-08, PRF-09, PRF-10"
run_test "PRF-10 (<empty> Test)" "$PROJECT_DIR/tests/core/profile/run_prf_10_test.sh" "PRF-10"

# ========================================================================
# Chess960 (ME-14, SPEC §14)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CHESS960 (C960-01 bis C960-03, BOK-07)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/chess960" "C960-01, C960-02, C960-03, BOK-07"

# ========================================================================
# Remiserkennung (DRW-01 bis DRW-05)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "REMISERKENNUNG (DRW-01 bis DRW-05)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "core/draw" "DRW-01, DRW-02, DRW-03, DRW-04, DRW-05"

# ========================================================================
# EPD-Testsuiten (EXT-21)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EPD-TESTSUITEN (EXT-21)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/epd" "EXT-21, ARG-09, NFR-04"

# ========================================================================
# Eröffnungsbuch (ME-16)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERÖFFNUNGSBUCH (ME-16)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/book/core" "BOK-01, BOK-02, BOK-03, BOK-04, BOK-05, BOK-06, BOK-07, BOK-08, BOK-09"

# ========================================================================
# Buch aus PGN (EXT-24)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "BUCH AUS PGN (EXT-24)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/book/from_pgn" "EXT-24"

# ========================================================================
# Buch-Lernen (EXT-43)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "BUCH-LERNEN (EXT-43)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/book/learning" "EXT-43"

# ========================================================================
# Bitbases (EXT-18)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "BITBASES (EXT-18)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/bitbases" "EXT-18"

# ========================================================================
# Syzygy Tablebases (ME-17)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SYZYGY TABLEBASES (ME-17)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/syzygy" "TB-01, TB-02, TB-03, TB-04"

# ========================================================================
# Zeitmanagement (ME-12, ME-23)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
# Timing-Tests entfernt - zu lang für automatisierte Testläufe
# Ausführung separat mit: ./tests/core/timing/run_all_timing_tests.sh
# ========================================================================


# Werkzeuge (TOOL-01 bis TOOL-03, ARG-09)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "WERKZEUGE (TOOL-01 bis TOOL-03, ARG-09, BLD-05)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "tools" "TOOL-01, TOOL-02, TOOL-03, ARG-09, BLD-05"

# ========================================================================
# Zugannotierung (EXT-25)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ZUGANNOTIERUNG (EXT-25)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/annotate" "EXT-25"

# ========================================================================
# Monte-Carlo (EXT-54)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "MONTE-CARLO (EXT-54)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/montecarlo" "EXT-54"

# ========================================================================
# Fingerprint (EXT-52)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "FINGERPRINT (EXT-52)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/fingerprint" "EXT-52"

# ========================================================================
# SPSA (EXT-22)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SPSA (EXT-22)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "tools/spsa" "EXT-22"

# ========================================================================
# EXT-Tests: History-Tabellen, Singular Extensions, ProbCut, IIR
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EXT-TESTS: Suchfeatures (EXT-26, EXT-29, EXT-30, EXT-31, EXT-37)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "EXT-26: History-Tabellen" "$PROJECT_DIR/tests/core/search/test_ext_26_history.sh" "EXT-26"
run_test "EXT-29: Singular Extensions" "$PROJECT_DIR/tests/core/search/test_ext_29_singular.sh" "EXT-29"
run_test "EXT-30: ProbCut" "$PROJECT_DIR/tests/core/search/test_ext_30_probcut.sh" "EXT-30"
run_test "EXT-31: Internal Iterative Reduction" "$PROJECT_DIR/tests/core/search/test_ext_31_iir.sh" "EXT-31"
run_test "EXT-37: Kommende Wiederholungen" "$PROJECT_DIR/tests/core/search/test_ext_37_repetition.sh" "EXT-37"

# ========================================================================
# EXT-Tests: Bewertungsfeatures (EXT-34, EXT-35, EXT-36, EXT-38)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EXT-TESTS: Bewertungsfeatures (EXT-34, EXT-35, EXT-36, EXT-38)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "EXT-34: Drohungen und Raum" "$PROJECT_DIR/tests/core/eval/test_ext_34_threats.sh" "EXT-34"
run_test "EXT-35: Figurenterme und Muster" "$PROJECT_DIR/tests/core/eval/test_ext_35_pieces.sh" "EXT-35"
run_test "EXT-36: Remis-Skalierung und Matthilfe" "$PROJECT_DIR/tests/core/eval/test_ext_36_draw.sh" "EXT-36"
run_test "EXT-38: Komplexität im Endspiel" "$PROJECT_DIR/tests/core/eval/test_ext_38_complexity.sh" "EXT-38"

# ========================================================================
# EXT-Tests: Zeitmanagement (EXT-39)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EXT-TESTS: Zeitmanagement (EXT-39)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "EXT-39: Bullet-Korrektur" "$PROJECT_DIR/tests/core/timing/test_ext_39_bullet.sh" "EXT-39"

# ========================================================================
# EXT-Tests: Phase 2 - Mittelpriorität
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EXT-TESTS: Phase 2 - Mittelpriorität (EXT-28, EXT-42, EXT-44)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "EXT-28: Tuner-Daten & Gradienten-Tuning" "$PROJECT_DIR/tests/tools/tuner/test_ext_28_tuner.sh" "EXT-28"
run_test "EXT-42: Modus ohne Syzygy" "$PROJECT_DIR/tests/features/syzygy/test_ext_42_no_syzygy.sh" "EXT-42"
run_test "EXT-44: Bitbases in Suche" "$PROJECT_DIR/tests/features/bitbases/test_ext_44_bitbases.sh" "EXT-44"

# ========================================================================
# EXT-Tests: Phase 3 - Analyseoptionen & MCTS
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EXT-TESTS: Phase 3 - Analyseoptionen & MCTS (EXT-45, EXT-47, EXT-48, EXT-49)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "EXT-45: Profil-Prüfung" "$PROJECT_DIR/tests/core/profile/test_ext_45_checkprofile.sh" "EXT-45"
run_test "EXT-47: Sichere Schachs in Königssicherheit" "$PROJECT_DIR/tests/core/eval/test_ext_47_king_safety.sh" "EXT-47"
run_test "EXT-48: Startdatei" "$PROJECT_DIR/tests/core/cli/test_ext_48_startfile.sh" "EXT-48"
run_test "EXT-49: Analyseoptionen" "$PROJECT_DIR/tests/core/uci/test_ext_49_analyse_options.sh" "EXT-49"

# ========================================================================
# EXT-Tests: Phase 3 - Trainingsmodus & Menschliche Fehler
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EXT-TESTS: Phase 3 - Trainingsmodus & Menschliche Fehler (EXT-51, EXT-55)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "EXT-51: Vorgabepartien und Trainingsmodus" "$PROJECT_DIR/tests/core/cli/test_ext_51_odds_training.sh" "EXT-51"
run_test "EXT-55: Menschliche Fehler" "$PROJECT_DIR/tests/features/strength/test_ext_55_human_errors.sh" "EXT-55"

# ========================================================================
# EXT-Tests: Phase 4 - 100% Abdeckung
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "EXT-TESTS: Phase 4 - 100% Abdeckung (EXT-46)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test "EXT-46: Werkzeug zur Elo-Kalibrierung" "$PROJECT_DIR/tests/tools/test_ext_46_elo_calibration.sh" "EXT-46"

# ========================================================================
# Stellungslernen (EXT-56)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "STELLUNGSLERNEN (EXT-56)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/position_learning" "EXT-56"

# ========================================================================
# Swindle-Modus (EXT-50)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "SWINDLE-MODUS (EXT-50)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "features/swindle" "EXT-50"

# ========================================================================
# Build & Qualitätssicherung (BLD-01 bis BLD-05, EXT-59)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "BUILD & QUALITÄTSSICHERUNG (BLD-01 bis BLD-05, EXT-59)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "core/build" "BLD-01, BLD-02, BLD-03, BLD-04, BLD-05, EXT-59"

# ========================================================================
# Performance (NFR-02, NFR-04, NFR-06)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
# Performance-Tests wurden entfernt - zu lang für automatisierte Testläufe
# Ausführung separat mit: ./tests/run_performance_tests.sh
# ========================================================================


# Tuner (TUN-01 bis TUN-04)
# ========================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "TUNER (TUN-01 bis TUN-04)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

run_test_dir "tools/tuner" "TUN-01, TUN-02, TUN-03, TUN-04"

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
