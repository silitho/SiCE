#!/bin/bash
# SiCE - Profile Test Wrapper
# Wird vom CI-Workflow aufgerufen
# Ruft das eigentliche run_all_prf_tests.sh Skript auf

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"

echo "========================================"
echo "SiCE - Running Profile Tests (CI)"
echo "========================================"
echo ""

# Führe die eigentlichen Profile-Tests aus
"$PROJECT_DIR/tests/profile/run_all_prf_tests.sh"

exit $?
