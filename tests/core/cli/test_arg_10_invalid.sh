#!/bin/bash
# ARG-10 unknown parameter or command, number expected
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "ARG-10  message on stderr, exit code 2, nothing on stdout"
while IFS='|' read -r args msg; do
    out="$("$ENGINE" $args < /dev/null 2>"$TMP/err")"; rc=$?
    eq "sice $args: exit code" "$rc" "2"
    has "sice $args: message" "$(cat "$TMP/err")" "^$msg"
    has "sice $args: hint" "$(cat "$TMP/err")" "try 'sice --help'"
    eq "sice $args: stdout" "$out" ""
done <<'T'
--gibtsnicht|error: unknown argument: --gibtsnicht$
--hash abc|error: --hash needs a number$
--threads abc|error: --threads needs a number$
gibtsnicht|error: unknown command
T
finish
