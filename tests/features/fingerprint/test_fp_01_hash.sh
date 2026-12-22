#!/bin/bash
# EXT-52 fingerprint (style numbers, no hash)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-52  fingerprint"
out="$(cd "$PROJECT_DIR" && sice fingerprint tal games 6 depth 5 2>&1)"; eq "exit code" "$?" "0"
has "table with the columns default and tal" "$out" ' default +tal *$'
ok "rows with numbers" test "$(printf '%s\n' "$out" | grep -cE '^[A-Z].*[0-9.]+ +.*[0-9.]+')" -ge 7
sice fingerprint gibtsnicht > "$TMP/o" 2>&1; eq "missing profile: exit code" "$?" "1"
has "missing profile: message" "$(cat "$TMP/o")" '^info string error: personality file not found: '
sice fingerprint > "$TMP/o" 2>&1; eq "no profile: exit code" "$?" "2"
has "no profile: message" "$(cat "$TMP/o")" '^info string error: usage: fingerprint '
finish
