#!/bin/bash
# STR-01 to STR-06; STR-07 is test_str07_elo_calibration.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "STR-01"
eq "bench after PersonalityFile <empty>" "$(nodes "$(uci "$PF $PROJECT_DIR/profiles/tal.txt" "$PF <empty>" bench)")" "$(nodes "$(sice bench)")"
section "STR-02"
L="setoption name UCI_LimitStrength value true"
for t in "1500 400" "2000 14000"; do
    n="$(info_val "$(uci "setoption name RandomSeed value 1" "$L" "setoption name UCI_Elo value ${t% *}" "position startpos" "go movetime 3000")" nps)"
    ok "Elo ${t% *}: nps $n < ${t#* }" test -n "$n" -a "${n:-99999}" -lt "${t#* }"
done
py <<'P'
from uciclient import *
TABLE = {800: (14, 940), 1000: (20, 650), 1200: (38, 360), 1400: (96, 100), 1500: (171, 0), 1600: (2800, 0), 1800: (6400, 0),
         2000: (11200, 0), 2200: (19500, 0), 2400: (40500, 0), 2600: (86000, 0), 2800: (216000, 0)}
def between(elo):                                            # row below, row above, part of the way
    a = max([x for x in TABLE if x <= elo]); b = min([x for x in TABLE if x > elo], default=a)
    return TABLE[a], TABLE[b], (elo - a) / (b - a) if b > a else 0
def nps(elo): a, b, t = between(elo); return a[0] * (b[0] / a[0]) ** t
def blur(elo): a, b, t = between(elo); return a[1] + (b[1] - a[1]) * t
e = Engine({"UCI_LimitStrength": "true"}); levels = range(800, 2801, 20); seeds = (1, 2, 3, 4, 5)
bad = {k: [] for k in ("nps", "blur", "bookdepth", "random")}; moves = set()
for seed in seeds:
    for elo in levels:
        e.option("RandomSeed", seed); e.send(f"setoption name UCI_Elo value {elo}"); e.ready()
        line = [l for l in e.log if l.startswith("info string strength: ")][-1]
        got = {k: int(value(line, k)) for k in ("elo", "nps", "blur", "bookdepth")}   # elo includes the random part
        moves.add(got["elo"] - elo)
        if not 800 <= got["elo"] <= 2800 or abs(got["elo"] - elo) > 25: bad["random"].append((elo, line))
        if abs(got["nps"] - nps(got["elo"])) > 0.51: bad["nps"].append((elo, line, nps(got["elo"])))
        if abs(got["blur"] - blur(elo)) >= 1: bad["blur"].append((elo, line, blur(elo)))
        depth = got["nps"] * 256 // 100000
        if got["bookdepth"] != depth if got["nps"] <= 100000 else got["bookdepth"] < 256: bad["bookdepth"].append((elo, line, depth))
e.quit()
n = f"{len(levels)} levels, {len(seeds)} seeds"
check(f"random part at most 25, elo stays between 800 and 2800, {n}", not bad["random"] and len(moves) > 3, bad["random"][:2] or sorted(moves))
check("nps follows the table, geometric in between", not bad["nps"], bad["nps"][:2] or "")
check("blur follows the table without the random part", not bad["blur"], bad["blur"][:2] or "")
check("book depth is nps * 256 / 100000", not bad["bookdepth"], bad["bookdepth"][:2] or "")
P
section "STR-03  table in help.md"
while read -r elo nps blur; do
    has "$elo: $nps / $blur" "$(LC_ALL=C sed $'s/\xe2\x80\xaf//g; s/ //g' "$PROJECT_DIR/help.md" | grep '^|')" "^\\|$elo\\|$nps\\|$blur\\|"
done <<'T'
800 14 940
1500 171 0
2000 11200 0
2800 216000 0
T
section "STR-04, STR-05"
# RandomSeed is set again before each Elo value, so the random part is the same everywhere
lines=("$L"); for e in $(seq 800 100 2800); do lines+=("setoption name RandomSeed value 1" "setoption name UCI_Elo value $e"); done
out="$(uci "${lines[@]}" | grep '^info string strength: ' | tail -21)"
eq "format of all messages" "$(printf '%s\n' "$out" | grep -cE '^info string strength: elo [0-9]+ nps [0-9]+ blur [0-9]+ bookdepth ')" "21"
eq "nps never falls, blur never rises" "$(printf '%s\n' "$out" | awk '{if (NR>1 && ($6<n || $8>b)) bad++; n=$6; b=$8} END{print bad+0}')" "0"
has "UCI_LimitStrength also prints the message" "$(uci "$L")" '^info string strength: elo '
section "STR-02  fixed depth or nodes"
py <<'P'
from uciclient import *
LIMIT = {"UCI_LimitStrength": "true", "UCI_Elo": 1200}
def go(g, **o):
    e = Engine(o); r = e.go("startpos", g); e.quit(); return r
for g in ("depth 5", "nodes 1000"):
    ms, m, _ = go(g, **LIMIT); check(f"Elo 1200, go {g}: at most 1 s", bool(m) and ms <= 1000, f"{ms:.0f} ms")
# the speed of the level still counts where time ends the search
_, _, ls = go("movetime 1000 nodes 100000", **LIMIT)
n = [int(l.split(" nodes ")[1].split()[0]) for l in ls if l.startswith("info depth") and " nodes " in l]
check("Elo 1200, go movetime 1000 nodes 100000: still slow", bool(n) and max(n) <= 200, max(n, default=None))
ms, _, _ = go("nodes 100", NpsLimit=100); check("option NpsLimit 100, go nodes 100: still slow", ms >= 700, f"{ms:.0f} ms")
P
section "STR-06"
n="$(info_val "$(uci "setoption name NpsLimit value 5000" "position startpos" "go movetime 3000")" nps)"
ok "NpsLimit 5000: nps $n <= 5500" test -n "$n" -a "${n:-99999}" -le 5500
ev() { white_eval "$(uci "setoption name RandomSeed value $1" "setoption name EvalBlur value 200" "position startpos" eval)"; }
eq "EvalBlur 200, same seed" "$(ev 1)" "$(ev 1)"
ok "EvalBlur 200, other seed" test "$(ev 1)" != "$(ev 2)"
finish
