#!/bin/bash
# ARG-06 --syzygy
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-06"
has "wrong path" "$(printf 'uci\n' | sice --syzygy /gibtsnicht 2>&1)" '^info string error: no Syzygy tables found in /gibtsnicht$'
need_syzygy "ARG-06 with tables" && has "real path" "$(printf 'uci\n' | sice --syzygy "$SYZYGY" 2>&1)" '^info string syzygy: [0-9]+ tables, max [3-7] pieces$'
finish
