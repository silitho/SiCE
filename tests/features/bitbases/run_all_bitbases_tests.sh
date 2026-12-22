#!/bin/bash
# SiCE - all tests of tests/features/bitbases
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/bitbases
run_summary
