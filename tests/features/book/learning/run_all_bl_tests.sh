#!/bin/bash
# SiCE - all tests of tests/features/book/learning
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/run.sh"
run_dir features/book/learning
run_summary
