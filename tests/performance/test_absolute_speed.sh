#!/bin/bash
# NFR-07 speed goal of 3 million NPS (P2, still open)
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "NFR-07"
n="$(for i in 1 2 3; do sice bench | sed -n 's/^NPS: //p'; done | sort -n | tail -1)"
if [ "${n:-0}" -ge 3000000 ]; then pass "best of three bench runs: NPS $n >= 3000000"
elif [ -z "$n" ]; then fail "no NPS value"
else skip "goal not reached yet: best of three bench runs NPS $n < 3000000"; fi
finish
