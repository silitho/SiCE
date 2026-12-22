#!/bin/bash
# SiCE - all tests of tests/features/swindle
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/swindle
run_summary
