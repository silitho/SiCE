#!/bin/bash
# SiCE - all tests of tests/core/eval
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/eval
run_summary
