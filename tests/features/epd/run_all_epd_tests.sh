#!/bin/bash
# SiCE - all tests of tests/features/epd
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/epd
run_summary
