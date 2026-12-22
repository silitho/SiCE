#!/bin/bash
# SiCE - all tests of tests/tools/fuzz
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir tools/fuzz
run_summary
