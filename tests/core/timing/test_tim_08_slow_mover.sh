#!/bin/bash
# TIM-08 SlowMover
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "TIM-08"
py <<'P'
from uciclient import *
GAME = "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7 f1e1 b7b5 a4b3 d7d6 c2c3 e8g8 h2h3 c6b8 d2d4 b8d7".split()
ROUNDS = 5         # a single run over 20 moves varies by 10 points and more, so 100 moves are averaged
t = {100: [], 50: [], 200: []}
for r in range(ROUNDS):
    for v in ((100, 50, 200) if r == 0 else (100, 50)):      # alternating, so that both see the same load
        e = Engine({"SlowMover": v})
        for i in range(1, 21):                               # 20 moves, always with the same clock
            ms, _, _ = e.go("startpos moves " + " ".join(GAME[:i]), "wtime 10000 btime 10000")
            t[v].append(ms if ms is not None else 1e9)
        e.quit()
mean = {v: sum(x) / len(x) for v, x in t.items()}
check("SlowMover 50: at most 60 % of the time at 100", mean[50] <= 0.6 * mean[100], f"{mean[50]:.0f} ms and {mean[100]:.0f} ms, {100 * mean[50] / mean[100]:.0f} %")
check("SlowMover 200: more time than at 100", mean[200] > mean[100], f"{mean[200]:.0f} ms")
P
finish
