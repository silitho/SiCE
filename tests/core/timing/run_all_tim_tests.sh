#!/bin/bash
# SiCE - all tests of tests/core/timing
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/timing
run_summary
