#!/bin/bash
# SiCE - all tests of tests/features/annotate
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/annotate
run_summary
