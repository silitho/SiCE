#!/bin/bash
# EXT-71 thinking time by node share (compile switch NodeShareTime, off)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

section "EXT-71  switch off"
eq "state of NodeShareTime" "$(state NodeShareTime)" false

section "EXT-71  switched on"
if ! variant NodeShareTime true NodeShareTime; then fail "NodeShareTime = true: build" "$CMAKE_OUT"; finish; fi
eq "bench is the same with the switch" "$(bench_of "$PROG")" "$BENCH_NODES"

# the factor 0.6 to 1.6 changes the time of single positions; MultiPV 2 leaves it alone
py "$ENGINE" "$PROG" <<'P'
import sys
from uciclient import *
def times(program, **o):
    os.environ["SICE_ENGINE"] = program; e = Engine(o); r = []
    for f in wac(300)[::12]:
        e.send("ucinewgame"); r.append(e.go("fen " + f, "wtime 20000 btime 20000", 30)[0])
    e.quit(); return r
def changed(a, b): return sum(not 0.8 <= y / max(x, 1) <= 1.25 for x, y in zip(a, b))
off, on = sys.argv[1], sys.argv[2]
a = times(off); again = changed(a, times(off)); c = changed(a, times(on))
check("with a clock the switch changes the time of some positions", c >= 4 and c > again, f"{c} of {len(a)} differ by more than a quarter, same program twice: {again}")
a = times(off, MultiPV=2); c = changed(a, times(on, MultiPV=2))
check("MultiPV 2: no effect", c <= 4, f"{c} of {len(a)} differ by more than a quarter")
P

section "EXT-71  TIM-02 to TIM-08 with the switch on"
for t in "$TESTS_DIR"/core/timing/test_tim_0[2-8]_*.sh; do
    out="$(SICE_ENGINE="$PROG" bash "$t" 2>&1)"; rc=$?
    ok "$(basename "$t" .sh): $(printf '%s\n' "$out" | tail -1)" test $rc -eq 0
    [ $rc -eq 0 ] || printf '%s\n' "$out" | grep FAIL | sed 's/^/        | /'
done
finish
