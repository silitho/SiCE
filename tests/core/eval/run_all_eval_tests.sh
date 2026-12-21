#!/bin/bash
# SiCE - Eval Test Wrapper
# Wird vom CI-Workflow aufgerufen
# Ruft das eigentliche run_all_evl_tests.sh Skript auf

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"

echo "========================================"
echo "SiCE - Running Eval Tests (CI)"
echo "========================================"
echo ""

# Führe die eigentlichen Eval-Tests aus
"$PROJECT_DIR/tests/core/eval/run_all_evl_tests.sh"

exit $?
