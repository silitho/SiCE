#!/bin/bash
# SiCE - all folders with timing, performance and the hash suite (security: validation/security/run_security_tests.sh)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/./lib/run.sh"
. "$TESTS_DIR/lib/folders.sh"
for d in $QUICK_DIRS $TIMED_DIRS; do run_dir "$d"; done
run_files "Hash" "$TESTS_DIR/validation/hash/run_all_hash_tests.sh"
run_summary
