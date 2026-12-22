#!/bin/bash
# EXT-45 further cases of checkprofile (no PRF ID in the SPEC)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-45  kinds of problems"
while IFS='|' read -r t text pat; do
    printf "$text" > "$TMP/p.txt"
    out="$(sice checkprofile "$TMP/p.txt" 2>&1)"; rc=$?
    if [ $rc = 1 ] && printf '%s\n' "$out" | grep -Eq "$pat"; then pass "$t"; else fail "$t (code $rc)" "$out"; fi
done <<'T'
unknown option|setoption name UnknownOption value 100\n|line 1: .*UnknownOption
value outside the range|setoption name Contempt value -9999\n|line 1: .*Contempt
invalid value|setoption name Contempt value abc\n|line 1: .*Contempt
missing value|setoption name Contempt\n|line 1: 
option set twice|setoption name PawnValueMg value 100\nsetoption name PawnValueMg value 150\n|line 2: .*PawnValueMg
PersonalityFile in a profile|setoption name PersonalityFile value x.txt\n|line 1: .*PersonalityFile
Personality in a profile|setoption name Personality value Tal\n|line 1: .*Personality
T
out="$(sice checkprofile /gibtsnicht.txt 2>&1)"; eq "missing file: exit code" "$?" "1"
finish
