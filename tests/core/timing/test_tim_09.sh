#!/bin/bash
# TIM-09, NFR-03 no loss on time. Long run, usage: [games, 1000] [concurrency, 1]
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

. "$TESTS_DIR/lib/match.sh"
GAMES="${1:-1000}"
section "TIM-09  $GAMES games, 10 s + 0.1 s, Move Overhead 50 (default)"
if play sice_vs_stockfish "$GAMES" "${2:-1}" --opponent-elo 2900; then
    if [ $MATCH_CODE != 0 ]; then fail "match not usable"
    else
        py "$MATCH_PGN" "$GAMES" <<'P'
import re, sys
from uciclient import *
games = open(sys.argv[1], encoding="utf-8", errors="replace").read().split("[Event ")[1:]
lost = 0
for g in games:
    t = dict(re.findall(r'^\[(\w+) "(.*)"\]', "[Event " + g, re.M))
    if "time" in t.get("Termination", "").lower():
        lost += (t["Result"] == "0-1") if t["White"] == "SiCE" else (t["Result"] == "1-0")
n = len(games)
check("SiCE never loses on time", lost == 0 and n >= int(sys.argv[2]), f"{lost} of {n} games")
if n < 1000: skip("the SPEC asks for 1000 games")
P
    fi
fi
finish
