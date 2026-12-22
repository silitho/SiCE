#!/bin/bash
# ARG-03 --hash
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-03"
has "--hash 128 is the default" "$(printf 'uci\n' | sice --hash 128)" '^option name Hash type spin default 128 min 1 max 65536$'
finish
