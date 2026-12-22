#!/bin/bash
# SiCE - PRF-09
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_files "PRF-09" "$TESTS_DIR"/core/profile/test_prf_09_*.sh
run_summary
