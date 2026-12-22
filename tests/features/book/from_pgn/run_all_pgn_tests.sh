#!/bin/bash
# SiCE - all tests of tests/features/book/from_pgn
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/run.sh"
run_dir features/book/from_pgn
run_summary
