#!/bin/bash
# SiCE - Security Test Runner (bash 3.2 compatible)
# Führt alle Security-Tests aus
#
# Usage:
#   ./run_security_tests.sh              # Alle Tests ausführen
#   ./run_security_tests.sh --category input     # Nur Input-Tests
#   ./run_security_tests.sh --category memory   # Nur Memory-Tests
#   ./run_security_tests.sh --category static   # Nur Static Analysis-Tests
#   ./run_security_tests.sh --list       # Alle verfügbaren Tests auflisten

# set -euo pipefail  # Kommentiert, um alle Tests auszufuehren auch wenn einer fehlschlaegt

# Konfiguration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ENGINE="$PROJECT_ROOT/build/sice"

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
CRITICAL_ISSUES=0
HIGH_ISSUES=0
MEDIUM_ISSUES=0
LOW_ISSUES=0

# Test-Verzeichnisse
TEST_DIRS=(
    "input"
    "memory"
    "integer"
    "concurrency"
    "static_analysis"
    "valgrind"
    "fuzzing"
)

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
run_test() {
    local test_id="$1"
    local test_title="$2"
    local test_category="$3"
    local test_priority="$4"
    local test_script="$5"
    local full_path="$SCRIPT_DIR/$test_script"
    
    # Prüfen ob das Skript existiert
    if [ ! -f "$full_path" ]; then
        log_warning "Testskript nicht gefunden: $full_path"
        SKIPPED_TESTS=$((SKIPPED_TESTS + 1))
        return 1
    fi
    
    # Prüfen ob die Kategorie passt (falls angefordert)
    if [ -n "$CATEGORY" ] && [ "$test_category" != "$CATEGORY" ]; then
        return 0
    fi
    
    echo ""
    echo "=========================================="
    echo "Test: $test_id - $test_title"
    echo "Category: $test_category | Priority: $test_priority"
    echo "=========================================="
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    
    # Test ausführen
    if [ -x "$full_path" ]; then
        if bash "$full_path" 2>&1 | tee "$SCRIPT_DIR/results/${test_id}.log"; then
            log_success "$test_id: $test_title - PASSED"
            PASSED_TESTS=$((PASSED_TESTS + 1))
            return 0
        else
            log_error "$test_id: $test_title - FAILED"
            FAILED_TESTS=$((FAILED_TESTS + 1))
            return 1
        fi
    else
        log_error "$test_id: $test_title - NOT EXECUTABLE"
        FAILED_TESTS=$((FAILED_TESTS + 1))
        return 1
    fi
}

# Funktion zum Erstellen des Results-Verzeichnisses
init_results() {
    if [ ! -d "$SCRIPT_DIR/results" ]; then
        mkdir -p "$SCRIPT_DIR/results"
    fi
    if [ ! -d "$SCRIPT_DIR/results/logs" ]; then
        mkdir -p "$SCRIPT_DIR/results/logs"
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
    
    for arg in "$@"; do
        case "$arg" in
            --category)
                shift
                CATEGORY="$1"
                ;;
            --list)
                LIST_ONLY=true
                ;;
            --help)
                echo "Usage: $0 [OPTIONS]"
                echo ""
                echo "Options:"
                echo "  --category <cat>   Run tests from specific category (input, memory, etc.)"
                echo "  --list              List all available tests"
                echo "  --help              Show this help"
                exit 0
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
    
    init_results
    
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
    
    if [ $FAILED_TESTS -gt 0 ]; then
        echo ""
        log_error "Einige Security-Tests fehlgeschlagen!"
        exit 1
    else
        echo ""
        log_success "Alle Security-Tests bestanden!"
        exit 0
    fi
}

# Skript starten
main "$@"
