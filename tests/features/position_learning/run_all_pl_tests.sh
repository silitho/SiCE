#!/bin/bash
# SiCE - all tests of tests/features/position_learning
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/position_learning
run_summary
