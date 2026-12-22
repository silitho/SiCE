#!/bin/bash
# SiCE - PRF-10
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_files "PRF-10" "$TESTS_DIR/core/profile/test_prf_10_empty.sh"
run_summary
