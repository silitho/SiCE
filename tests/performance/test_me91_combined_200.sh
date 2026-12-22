#!/bin/bash
# ME-91 (NFR-10) 100 games each against Stockfish and Arasan. Long run, usage: [games per opponent, 100] [concurrency, 1]
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

exec "$TESTS_DIR/performance/test_nfr10_top5_engines.sh" "${1:-100}" "${2:-1}"
