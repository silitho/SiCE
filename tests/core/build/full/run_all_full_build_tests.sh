#!/bin/bash
# SiCE - all tests of tests/core/build/full
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/run.sh"
run_dir core/build/full
run_summary
