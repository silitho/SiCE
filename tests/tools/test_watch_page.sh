#!/bin/bash
# WATCH-01 to WATCH-16 spectator page of the tests (tools/watch). Needs no fastchess and no engine matches.
# The part in the browser needs Node with Playwright and Chromium.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
HERE="$TESTS_DIR/tools"

report() { local mark text; while read -r mark text; do
    case "$mark" in PASS) pass "$text" ;; FAIL) fail "$text" ;; *) printf '        | %s %s\n' "$mark" "$text" ;; esac
done; }

section "WATCH-01 to WATCH-10, WATCH-12 to WATCH-16  server and data"
report < <(python3 -B "$HERE/watch_page_test.py" "$PROJECT_DIR" "$TMP/api" 2>&1 || echo "FAIL the test program stopped early")

section "WATCH-11, WATCH-16  page in the browser"
if command -v node >/dev/null && node -e "require('playwright')" 2>/dev/null; then
    report < <(node "$HERE/watch_page_browser.js" "$HERE/watch_page_test.py" "$PROJECT_DIR" "$TMP/web" 2>&1 \
        || echo "FAIL the browser test stopped early")
else
    skip "WATCH-11 needs Node with Playwright"
fi
finish
