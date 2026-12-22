#!/bin/bash
# EXT-44 weaker play through MultiPV (Skill Level); the file name is kept for the CI
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-44"
has "option" "$(printf 'uci\n' | sice)" '^option name Skill Level type spin default 20 min 0 max 20$'
eq "Skill Level 20: bench unchanged" "$(nodes "$(sice --option "Skill Level=20" bench)")" "$BENCH_NODES"
py <<'P'
from uciclient import *
e = Engine({"Skill Level": 0}); moves = set(); depth = 0
for s in range(1, 21):
    e.option("RandomSeed", s); e.send("ucinewgame")
    _, m, l = e.go("startpos", "movetime 500"); moves.add(m)
    depth = max(depth, max(int(value(x, "depth")) for x in infos(l)))
check("Skill Level 0: different bestmoves with 20 seeds", len(moves) > 1, sorted(moves))
check("Skill Level 0: info lines end at depth 1", depth == 1, depth)
e.option("Skill Level", 3); _, _, l = e.go("startpos", "movetime 500")
check("Skill Level 3: info lines end at depth 4", max(int(value(x, "depth")) for x in infos(l)) == 4)
e.quit()
P
finish
