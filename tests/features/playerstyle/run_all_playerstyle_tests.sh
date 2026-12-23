#!/bin/bash
# SiCE - all tests of tests/features/playerstyle
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/playerstyle
run_summary
