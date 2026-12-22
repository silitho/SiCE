#!/bin/bash
# SiCE - all tests of tests/core/uci
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/uci
run_summary
