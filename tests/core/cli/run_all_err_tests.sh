#!/bin/bash
# SiCE - ERR-01 to ERR-07
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_files "ERR-01 to ERR-07" "$TESTS_DIR"/core/cli/test_err_*.sh "$TESTS_DIR/core/cli/test_cli_errors.sh" "$TESTS_DIR/tools/fuzz/fuzz_test.sh"
run_summary
