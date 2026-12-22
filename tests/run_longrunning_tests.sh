#!/bin/bash
# SiCE - timing and performance, on an idle computer; SICE_LONG=1 also plays the engine matches (many hours)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/./lib/run.sh"
. "$TESTS_DIR/lib/folders.sh"
for d in $TIMED_DIRS; do run_dir "$d"; done
run_summary
