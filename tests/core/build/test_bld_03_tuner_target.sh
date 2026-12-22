#!/bin/bash
# BLD-03 sice has no tuner commands (the program tuner itself: tools/tuner, its target: core/build/full)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "BLD-03"
sice tuner > "$TMP/o" 2> "$TMP/e" < /dev/null; eq "sice tuner: exit code" "$?" 2
has "sice tuner: message on stderr" "$(cat "$TMP/e")" '^error: unknown command: tuner$'
sice --data x > "$TMP/o" 2> "$TMP/e" < /dev/null; eq "sice --data x: exit code" "$?" 2
has "sice --data x: message on stderr" "$(cat "$TMP/e")" '^error: unknown argument: --data$'
finish
