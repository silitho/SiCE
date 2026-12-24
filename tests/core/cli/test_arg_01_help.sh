#!/bin/bash
# ARG-01 --help
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-01"
out="$("$ENGINE" --help < /dev/null 2>/dev/null)"; rc=$?
eq "exit code" "$rc" "0"
eq "first words" "$(printf '%s\n' "$out" | head -1 | cut -c1-11)" "usage: sice"
eq "-h prints the same" "$("$ENGINE" -h)" "$out"
for p in --help --version --hash --threads --profile --book --syzygy --option bench perft divide eval; do has "names $p" "$out" "(^|[ ,])$p( |,|\$)"; done

section "ARG-01  every command of the list exists"
# without arguments a command may fail, but SiCE must know it; an unknown one shows the difference
names="$(printf '%s\n' "$out" | sed -n '/^Commands/,/^Exit codes/p' | sed -n 's/^  \([a-z][a-z]*\)\( .*\)*$/\1/p')"
ok "the list was read" test "$(printf '%s\n' "$names" | wc -l)" -ge 10
has "a wrong name is rejected" "$(sice gibtsnicht </dev/null 2>&1)" 'unknown command'
for c in $names; do
    case "$c" in bench|perft|divide) a=(1) ;; speedtest) a=(1) ;; *) a=() ;; esac
    hasnt "$c" "$(cd "$TMP" && sice "$c" ${a[@]+"${a[@]}"} </dev/null 2>&1)" 'unknown command'
done
finish
