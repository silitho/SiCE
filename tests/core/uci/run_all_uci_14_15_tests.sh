#!/bin/bash
# SiCE - UCI-14, UCI-15
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_files "UCI-14, UCI-15" "$TESTS_DIR/core/uci/test_uci_14_currmove.sh" "$TESTS_DIR/core/uci/test_uci_15_unknown.sh"
run_summary
