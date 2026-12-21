#!/bin/bash
# SiCE - Timing Test Wrapper
# Wird vom CI-Workflow aufgerufen
# Ruft das eigentliche run_all_tim_tests.sh Skript auf

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"

echo "========================================"
echo "SiCE - Running Timing Tests (CI)"
echo "========================================"
echo ""

# Führe die eigentlichen Timing-Tests aus
"$PROJECT_DIR/tests/core/timing/run_all_tim_tests.sh"

exit $?
