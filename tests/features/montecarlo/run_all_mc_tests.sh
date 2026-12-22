#!/bin/bash
# SiCE - all tests of tests/features/montecarlo
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/montecarlo
run_summary
