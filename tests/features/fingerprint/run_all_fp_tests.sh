#!/bin/bash
# SiCE - all tests of tests/features/fingerprint
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir features/fingerprint
run_summary
