#!/bin/bash
# SiCE - Security Test Runner (bash 3.2 compatible)
# Führt alle Security-Tests aus
#
# Usage:
#   ./run_security_tests.sh              # Alle Tests ausführen
#   ./run_security_tests.sh --category input     # Nur Input-Tests
#   ./run_security_tests.sh --category memory   # Nur Memory-Tests
#   ./run_security_tests.sh --category static_analysis   # Nur Static Analysis-Tests
#   ./run_security_tests.sh --list       # Alle verfügbaren Tests auflisten

# set -euo pipefail  # Kommentiert, um alle Tests auszufuehren auch wenn einer fehlschlaegt

# Konfiguration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tests/common.sh"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Zähler
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
SKIPPED_TESTS=0
FAILED_IDS=""

# Test-Definitionen (nur existierende Skripte, bash 3.2 kompatibel)
# Format: "TestID|Titel|Kategorie|Priorität|Skriptpfad"
TESTS=(
    # Input Validation Tests
    "INP-001|FEN-Validierung|input|HIGH|tests/input/test_fen_validation.sh"
    
    # Memory Safety Tests (nur existierende Skripte)
    "MEM-001|Buffer Overflow Detection|memory|CRITICAL|tests/memory/test_buffer_overflow.sh"
    "MEM-004|Null Pointer Detection|memory|HIGH|tests/memory/test_null_pointer.sh"
    
    # Static Analysis Tests
    "STAT-001|Clang-Tidy Analysis|static_analysis|MEDIUM|tests/static_analysis/run_clang_tidy.sh"
    "STAT-003|Sanitizer Tests|static_analysis|MEDIUM|tests/static_analysis/run_sanitizers.sh"
    
    # Concurrency Tests (Thread Safety)
    "CON-001|Thread Safety Tests|concurrency|HIGH|tests/concurrency/test_thread_safety.sh"
    "CON-002|Race Condition Detection|concurrency|HIGH|tests/concurrency/test_race_conditions.sh"
    
    # Valgrind Tests
    "VAL-001|Valgrind Memory Leaks|valgrind|HIGH|tests/valgrind/run_valgrind_tests.sh")

# Log-Funktionen
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

log_error() {
    echo -e "${RED}[FAIL]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Funktion zum Ausführen eines einzelnen Tests
# Exit-Code des Skripts: 0 = bestanden, 77 = übersprungen, sonst fehlgeschlagen
run_test() {
    local test_id="$1"
    local test_title="$2"
    local test_category="$3"
    local test_priority="$4"
    local full_path="$SCRIPT_DIR/$5"
    local rc

    if [ -n "$CATEGORY" ] && [ "$test_category" != "$CATEGORY" ]; then
        return 0
    fi

    echo ""
    echo "=========================================="
    echo "Test: $test_id - $test_title"
    echo "Category: $test_category | Priority: $test_priority"
    echo "=========================================="

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    # PIPESTATUS: der Exit-Code des Tests zählt, nicht der von tee
    bash "$full_path" </dev/null 2>&1 | tee "$SCRIPT_DIR/results/${test_id}.log"
    rc=${PIPESTATUS[0]}

    if [ "$rc" -eq 0 ]; then
        log_success "$test_id: $test_title - PASSED"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    elif [ "$rc" -eq "$SKIP_CODE" ]; then
        log_warning "$test_id: $test_title - SKIPPED"
        SKIPPED_TESTS=$((SKIPPED_TESTS + 1))
    else
        log_error "$test_id: $test_title - FAILED (exit code $rc)"
        FAILED_TESTS=$((FAILED_TESTS + 1))
        FAILED_IDS="$FAILED_IDS $test_id"
    fi
}

# Funktion zum Anzeigen aller Tests
list_tests() {
    echo ""
    echo "=========================================="
    echo "Verfügbare Security-Tests"
    echo "=========================================="
    echo ""
    echo "Kategorien:"
    echo "-----------"
    
    # Kategorien aus TESTS extrahieren (ohne assoziative Arrays)
    local categories=""
    for test in "${TESTS[@]}"; do
        local cat=$(echo "$test" | cut -d'|' -f3)
        if ! echo "$categories" | grep -q "$cat"; then
            categories="$categories $cat"
        fi
    done
    
    for cat in $categories; do
        echo "  - $cat"
    done
    
    echo ""
    echo "Einzelne Tests:"
    echo "--------------"
    for test in "${TESTS[@]}"; do
        local id=$(echo "$test" | cut -d'|' -f1)
        local title=$(echo "$test" | cut -d'|' -f2)
        local cat=$(echo "$test" | cut -d'|' -f3)
        local prio=$(echo "$test" | cut -d'|' -f4)
        printf "  %-10s | %-40s | %s | %s\n" "$id" "$title" "$cat" "$prio"
    done
    
    echo ""
    echo "Ausführung:"
    echo "  ./run_security_tests.sh                    # Alle Tests"
    echo "  ./run_security_tests.sh --category input  # Nur Input-Tests"
    echo "  ./run_security_tests.sh --list            # Diese Liste"
}

# Funktion zum Parsen der Argumente
parse_args() {
    CATEGORY=""
    LIST_ONLY=false

    while [ $# -gt 0 ]; do
        case "$1" in
            --category)
                CATEGORY="${2:-}"
                [ "$CATEGORY" = "static" ] && CATEGORY="static_analysis"
                if ! printf '%s\n' "${TESTS[@]}" | cut -d'|' -f3 | grep -qx "$CATEGORY"; then
                    log_error "Keine Tests in Kategorie '$CATEGORY'. Übersicht: $0 --list"
                    exit 2
                fi
                shift 2
                ;;
            --list)
                LIST_ONLY=true
                shift
                ;;
            --help)
                echo "Usage: $0 [--category <name>] [--list] [--help]"
                exit 0
                ;;
            *)
                log_error "Unbekannte Option: $1"
                exit 2
                ;;
        esac
    done
}

# Hauptprogramm
main() {
    parse_args "$@"
    
    if [ "$LIST_ONLY" = true ]; then
        list_tests
        exit 0
    fi
    
    mkdir -p "$SCRIPT_DIR/results"
    
    echo "=========================================="
    echo "SiCE - Security Test Runner"
    echo "=========================================="
    echo ""
    
    if [ -n "$CATEGORY" ]; then
        echo "Kategorie: $CATEGORY"
    else
        echo "Alle Kategorien werden getestet"
    fi
    echo ""
    echo "Engine: $ENGINE"
    echo ""
    
    # Tests ausführen
    for test in "${TESTS[@]}"; do
        local id=$(echo "$test" | cut -d'|' -f1)
        local title=$(echo "$test" | cut -d'|' -f2)
        local cat=$(echo "$test" | cut -d'|' -f3)
        local prio=$(echo "$test" | cut -d'|' -f4)
        local script=$(echo "$test" | cut -d'|' -f5)
        
        run_test "$id" "$title" "$cat" "$prio" "$script"
    done
    
    # Zusammenfassung
    echo ""
    echo "=========================================="
    echo "Security Tests - Zusammenfassung"
    echo "=========================================="
    echo "Gesamt:     $TOTAL_TESTS Tests"
    echo "Bestanden:  $PASSED_TESTS ✅"
    echo "Fehlgeschlagen: $FAILED_TESTS ❌"
    echo "Übersprungen:  $SKIPPED_TESTS ⚠️"
    echo "=========================================="
    
    echo ""
    if [ $FAILED_TESTS -gt 0 ]; then
        log_error "Fehlgeschlagen:$FAILED_IDS"
        exit 1
    elif [ $PASSED_TESTS -eq 0 ]; then
        log_warning "Kein Test wurde ausgeführt, es gibt kein Ergebnis."
        exit $SKIP_CODE
    else
        log_success "Alle ausgeführten Security-Tests bestanden."
        exit 0
    fi
}

# Skript starten
main "$@"
