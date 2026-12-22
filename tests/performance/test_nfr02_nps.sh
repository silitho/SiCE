#!/bin/bash
# NFR-02 speed; the limit applies to Michael's Mac
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "NFR-02"
n="$(sice bench | sed -n 's/^NPS: //p')"
ok "bench: NPS $n >= 1000000" test "${n:-0}" -ge 1000000
finish
