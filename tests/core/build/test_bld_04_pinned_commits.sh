#!/bin/bash
# BLD-04 chess-library and Fathom are pinned to a commit
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "BLD-04"
if ! git -C "$PROJECT_DIR" rev-parse HEAD >/dev/null 2>&1; then skip "not a git repository"; finish; fi
for lib in chess-library Fathom; do
    # a versioned text file with the name of the library and a commit hash on one line
    l="$(git -C "$PROJECT_DIR" grep -IihE "$lib.*(^|[^0-9a-f])[0-9a-f]{40}([^0-9a-f]|\$)" -- '*.md' '*.txt' | head -1)"
    ok "$lib: commit $(printf '%s' "$l" | grep -oE '[0-9a-f]{40}' | head -1)" test -n "$l"
done
for f in include/chess-library/chess.hpp external/fathom/tbprobe.c; do
    ok "$f is in the repository" git -C "$PROJECT_DIR" ls-files --error-unmatch "$f" >/dev/null
done
finish
