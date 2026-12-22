#!/bin/bash
# ARG-10 missing values
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-10  missing value"
for a in --hash --threads --profile --book --syzygy --option; do
    "$ENGINE" $a < /dev/null > /dev/null 2>"$TMP/err"; rc=$?
    eq "sice $a: exit code" "$rc" "2"
    has "sice $a: message" "$(cat "$TMP/err")" "^error: missing value for $a\$"
done
for a in perft divide; do "$ENGINE" $a < /dev/null > /dev/null 2>&1; eq "sice $a without depth: exit code" "$?" "2"; done
finish
