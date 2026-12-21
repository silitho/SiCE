#!/bin/bash
# SiCE - Valgrind Test Runner
# Führt alle Valgrind-basierten Tests aus

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common.sh"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "=========================================="
echo "SiCE - Valgrind Tests"
echo "=========================================="
echo ""

TOTAL=0
PASSED=0
FAILED=0

run_test() {
    local test_name="$1"
    local test_script="$2"
    local full_path="$SCRIPT_DIR/$test_script"
    
    TOTAL=$((TOTAL + 1))
    
    if [ ! -f "$full_path" ]; then
        echo -e "${YELLOW}⚠️  Testskript nicht gefunden: $full_path${NC}"
        FAILED=$((FAILED + 1))
        return
    fi
    
    echo "--- $test_name ---"
    if bash "$full_path" 2>&1; then
        PASSED=$((PASSED + 1))
        echo -e "${GREEN}✅ BESTANDEN${NC}"
    else
        FAILED=$((FAILED + 1))
        echo -e "${RED}❌ FEHLGESCHLAGEN${NC}"
    fi
    echo ""
}

# Prüfe ob Valgrind installiert ist
if ! command -v valgrind &> /dev/null; then
    echo "Valgrind ist nicht installiert."
    echo "Installation auf Ubuntu/Debian: sudo apt-get install valgrind"
    echo "Installation auf macOS: brew install valgrind"
    echo ""
    echo -e "${YELLOW}⚠️  Valgrind-Tests können nicht ausgeführt werden${NC}"
    exit $SKIP_CODE
fi

# Führe alle Valgrind-Tests aus
run_test "Memory Leak Detection" "test_memory_leaks.sh"
run_test "Undefined Behavior Detection" "test_undefined_behavior.sh"

echo ""
echo "=========================================="
echo "Valgrind Tests - Zusammenfassung"
echo "=========================================="
echo "Tests: $TOTAL"
echo "Bestanden: $PASSED"
echo "Fehlgeschlagen: $FAILED"

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ ALLE VALGRIND TESTS BESTANDEN!${NC}"
    exit 0
else
    echo -e "${RED}❌ $FAILED VALGRIND TEST(S) FEHLGESCHLAGEN${NC}"
    exit 1
fi
