#!/bin/bash
# SiCE - all tests of tests/features/book/core
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/run.sh"
run_dir features/book/core
run_summary
