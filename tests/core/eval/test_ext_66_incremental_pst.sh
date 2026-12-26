#!/bin/bash
# EXT-66 incremental piece-square sums, EXT-64 tuned defaults
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-64"
has "PawnValueMg" "$(uci)" '^option name PawnValueMg type spin default 71 min 0 max 1200$'
eq "bench" "$(nodes "$(sice bench)")" "$BENCH_NODES"
eq "perft 5" "$(nodes "$(sice perft 5)")" 4865609

section "EXT-66  eval as in 0.3.25"
# 0.3.68 has other default values and more threats (EXT-96). With the parameters of 0.3.67 the evaluation is the old one.
OLD="$DATA/params_0_3_67.txt"
# 4271467 in 0.3.65 to 0.3.67; EXT-101 changed it, test_ext_switches.sh checks the old count without EXT-101
eq "bench with the parameters of 0.3.67" "$(nodes "$(sice --option "PersonalityFile=$OLD" bench)")" 4257625
# a profile sets everything else to the default, so the old defaults come first and the profile after them
for n in tal karpov; do cat "$OLD" "$PROJECT_DIR/profiles/$n.txt" > "$TMP/$n.txt"; done
# The values were written by 0.3.25: 50 positions of the WAC and 112 random games, 58 of them Chess960, with
# castling, en passant and promotions. eval sees the sums that were updated move by move.
py "$DATA/eval_0_3_25.txt" "$OLD" "$TMP" <<'P'
import sys
from uciclient import *
rows = [l.rstrip("\n").split(";") for l in open(sys.argv[1]) if not l.startswith("#")]
e = Engine()
def profile(name): return sys.argv[2] if name == "standard" else f"{sys.argv[3]}/{name}"
bad = {}
for c960, pos, *want in rows:
    e.option("UCI_Chess960", "true" if c960 == "1" else "false")
    e.send("position " + pos)
    for name, w in zip(("standard", "tal.txt", "karpov.txt"), want):        # profile changed in the same position
        e.option("PersonalityFile", profile(name))
        got = evaluate(e).get("white")
        if got != int(w): bad.setdefault((c960, name), []).append(f"{got} instead of {w}: {pos[:60]}")
for c960, kind in (("0", "standard chess"), ("1", "Chess960")):
    n = sum(r[0] == c960 for r in rows)
    for name in ("standard", "tal.txt", "karpov.txt"):
        b = bad.get((c960, name), []); check(f"{kind}, {name}: {n} positions", n > 40 and not b, "; ".join(b[:2]))
# the search makes and takes back moves: eval afterwards is unchanged
e.option("UCI_Chess960", "false"); e.option("PersonalityFile", profile("standard"))
ch = 0
for _, pos, w, *_ in rows[:12]:
    e.go(pos, "depth 8"); ch += evaluate(e).get("white") != int(w)
check("eval after a search", ch == 0, f"{ch} of 12 differ")
e.quit()
P
finish
