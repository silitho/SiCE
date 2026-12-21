#!/bin/bash
# SiCE - Perft Test Wrapper
# Wird vom CI-Workflow aufgerufen
# Ruft das eigentliche test_perft.sh Skript auf

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"

echo "========================================"
echo "SiCE - Running Perft Tests (CI)"
echo "========================================"
echo ""

# Führe die eigentlichen Perft-Tests aus
"$PROJECT_DIR/tests/core/perft/test_perft.sh"

exit $?
