#!/bin/bash
# SiCE - all tests of tests/tools/spsa
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir tools/spsa
run_summary
