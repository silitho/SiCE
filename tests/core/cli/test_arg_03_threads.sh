#!/bin/bash
# ARG-03 --threads
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-03"
has "--threads 2 is the default" "$(printf 'uci\n' | sice --threads 2)" '^option name Threads type spin default 2 min 1 max 256$'
finish
