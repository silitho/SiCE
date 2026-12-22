#!/bin/bash
# SiCE - test runner. Prints "ALL TESTS PASSED" (the CI looks for it) if no test failed.
# Usage: ./run_tests.sh          all functional tests, about 3 minutes
#        ./run_tests.sh --all    also core/timing and performance, about 10 more minutes, on an idle computer
# Engine matches (TIM-09, STR-07, NFR-05, NFR-09, NFR-10) are only listed, see tests/README.md.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/run.sh"
. "$TESTS_DIR/lib/folders.sh"
case "$1" in ""|--all) ;; *) echo "usage: run_tests.sh [--all]" >&2; exit 2 ;; esac
[ "$1" = --all ] || export SICE_QUICK=1    # leaves out the short matches of EXT-46 and EXT-69
for d in $QUICK_DIRS; do run_dir "$d"; done
if [ "$1" = --all ]; then for d in $TIMED_DIRS; do run_dir "$d"; done
else run_files "EXT-39" "$TESTS_DIR/core/timing/test_ext_39_bullet.sh"; fi
run_summary
