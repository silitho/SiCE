#!/bin/bash
# EXT-05 self-check of the MovePicker (ME-313): every legal move is delivered exactly once in the tree
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

section "EXT-05  normal build"
out="$("$ENGINE" --no-ini bench 2>&1)"
eq "bench" "$(nodes "$out")" "$BENCH_NODES"
hasnt "no line of the self-check" "$out" "MovePicker check"

section "EXT-05  SICE_CHECK_MOVEPICKER=ON"
if ! build movepicker sice -DSICE_CHECK_MOVEPICKER=ON; then fail "build" "$CMAKE_OUT"; finish; fi
PROG="$BUILD_DIR/sice"
has "the option is on in the build" "$(grep SICE_CHECK_MOVEPICKER "$BUILD_DIR/CMakeCache.txt")" '=ON$'
out="$("$PROG" --no-ini bench 2>&1)"; rc=$?
eq "exit code of bench" "$rc" 0
eq "bench: node count of the normal build" "$(nodes "$out")" "$BENCH_NODES"
line="$(printf '%s\n' "$out" | grep 'MovePicker check')"
has "one line without errors, three numbers above 0" "$line" '^MovePicker check: [1-9][0-9]* nodes, [1-9][0-9]* complete, [1-9][0-9]* moves, no errors$'
eq "no other line of the self-check" "$(printf '%s\n' "$line" | wc -l | tr -d ' ')" 1
n="$(printf '%s\n' "$line" | grep -oE '[0-9]+' | tr '\n' ' ')"
# shellcheck disable=SC2086
set -- $n
ok "complete nodes are a part of all nodes, moves are more than complete nodes ($n)" test "${2:-0}" -lt "${1:-0}" -a "${3:-0}" -gt "${2:-0}"
eq "perft 5" "$(nodes "$("$PROG" --no-ini perft 5 2>&1)")" 4865609

# bench has 1 thread and the standard options. The check ends the program at the first error, whatever is searched.
SICE_ENGINE="$PROG" py "$DATA/perft_positions.epd" <<'P'
import sys
from uciclient import *
special = [l.split(";")[0].strip() for l in open(sys.argv[1]) if ";" in l and not l.startswith("#")]
def run(title, options, fens, go="depth 8"):
    e = Engine(options); bad = []
    for f in fens:
        c960 = not set(f.split()[2]) <= set("KQkq-")
        e.option("UCI_Chess960", "true" if c960 else "false")
        _, move, ls = e.go("fen " + f, go, 120)
        if not move: bad.append((f, [l for l in ls if "MovePicker" in l][:1])); break
    err = [l for l in e.log if "MovePicker check" in l and "error" in l.split("MovePicker")[0]]
    rc = e.quit(); check(f"{title}: no error in {len(fens)} positions, exit code 0", not bad and not err and rc == 0, (rc, err[:1], bad[:1]) if bad or err or rc else "")
pos = wac(300)
run("perft positions of the SPEC, Chess960 among them", {}, special)
run("WAC", {}, pos[::6])
run("Tactical Mode", {"Tactical Mode": "true"}, pos[1::20], "depth 6")
run("4 threads", {"Threads": 4}, pos[2::20])
run("MultiPV 4", {"MultiPV": 4}, pos[3::20])
P
finish
