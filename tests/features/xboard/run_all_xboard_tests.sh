#!/bin/bash
# SiCE - all tests of tests/features/xboard
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/xboard
run_summary
