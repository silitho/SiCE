#!/bin/bash
# SiCE - all tests of tests/core/search
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/search
run_summary
