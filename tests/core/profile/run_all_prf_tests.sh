#!/bin/bash
# SiCE - all tests of tests/core/profile
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/profile
run_summary
