#!/bin/bash
# SiCE - MultiPV, Ponder, EXT-40, EXT-49, EXT-53
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_files "MultiPV, Ponder, EXT-40, EXT-49, EXT-53" "$TESTS_DIR/core/uci/test_multipv_ponder.sh" "$TESTS_DIR"/core/uci/test_ext_*.sh
run_summary
