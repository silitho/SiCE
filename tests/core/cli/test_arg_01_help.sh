#!/bin/bash
# ARG-01 --help
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-01"
out="$("$ENGINE" --help < /dev/null 2>/dev/null)"; rc=$?
eq "exit code" "$rc" "0"
eq "first words" "$(printf '%s\n' "$out" | head -1 | cut -c1-11)" "usage: sice"
eq "-h prints the same" "$("$ENGINE" -h)" "$out"
for p in --help --version --hash --threads --profile --book --syzygy --option bench perft divide eval; do has "names $p" "$out" "(^|[ ,])$p( |,|\$)"; done
finish
