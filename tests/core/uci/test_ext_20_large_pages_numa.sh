#!/bin/bash
# EXT-20 large pages and NUMA
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
LP="setoption name Large Pages value"; NP="setoption name NumaPolicy value"

section "EXT-20"
out="$(uci "$LP false" "$LP true" "$NP none" "$NP auto")"
has "option Large Pages" "$out" '^option name Large Pages type check default true$'
has "option NumaPolicy" "$out" '^option name NumaPolicy type combo default auto var auto var none$'
eq "one message for each setting" "$(printf '%s\n' "$out" | grep -cE '^info string (large pages: (on|off)|numa: [0-9]+ node\(s\), binding (on|off))$')" 4
eq "Large Pages false: off" "$(uci "$LP false" | sed -n 's/^info string large pages: //p' | tail -1)" off
eq "NumaPolicy none: binding off" "$(uci "$NP none" | sed -nE 's/^info string numa: .*binding //p' | tail -1)" off
for o in "Large Pages=false" "Large Pages=true" "NumaPolicy=none" "NumaPolicy=auto"; do eq "$o: bench" "$(nodes "$(sice --option "$o" bench)")" "$BENCH_NODES"; done

if [ "$(uname -s)" = Linux ]; then n="$(ls -d /sys/devices/system/node/node[0-9]* 2>/dev/null | wc -l | tr -d ' ')"; [ "$n" -gt 0 ] || n=1; else n=1; fi
if [ "$n" -eq 1 ]; then has "one node: binding off" "$(uci "$NP auto")" '^info string numa: 1 node\(s\), binding off$'
else skip "this computer has $n NUMA nodes"; fi

if grep -qE '\[(madvise|always)\]' /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null; then
    py <<'P'
from uciclient import *
def huge(e):
    return sum(int(l.split()[1]) for l in open(f"/proc/{e.p.pid}/smaps") if l.startswith("AnonHugePages")) // 1024
for v, want in (("true", "on"), ("false", "off")):
    e = Engine({"Hash": 256}); e.option("Large Pages", v); l = e.wait("^info string large pages", 10)[1]
    check(f"Large Pages {v}: {want}", l == "info string large pages: " + want, l)
    e.send("ucinewgame"); e.ready(); h = huge(e)
    if v == "true": check("the process has huge pages", h >= 128, f"{h} MB")
    elif "[madvise]" in open("/sys/kernel/mm/transparent_hugepage/enabled").read(): check("no huge pages", h < 128, f"{h} MB")
    e.quit()
P
else skip "Transparent Huge Pages: only on Linux with madvise or always"; fi
finish
