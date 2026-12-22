#!/bin/bash
# SiCE - all tests of tests/core/build
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/build
run_summary
