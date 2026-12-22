#!/bin/bash
# SiCE - all tests of tests/core/draw
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/draw
run_summary
