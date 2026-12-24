#!/bin/bash
# The charts in tests/charts/ show the numbers of TEST_STATUS.md and TEST_COVERAGE_MATRIX.md (ME-329)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib/common.sh"

section "Charts of the test status"
if out=$(python3 "$PROJECT_DIR/tests/tools/status_charts.py" --check 2>&1); then pass "$out"
else fail "$out (run: python3 tests/tools/status_charts.py)"; fi
finish
