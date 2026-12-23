#!/bin/bash
# EXT-76 aggressiveness values in fingerprint (FR-173). fingerprint does not write its games, so the counting of
# sacrifices and bad draws itself is not checked, only the limits, ranges and shares that follow from the table.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-76"
fp() { (cd "$PROJECT_DIR" && LIMIT=300 sice fingerprint tal "${@:2}" > "$TMP/$1" 2>&1); eq "$*: exit code" "$?" "0"; }
fp a games 20; fp b games 20; fp c games 20 seed 2; fp d games 1 depth 1; fp e games 8 depth 2 seed 3; fp f games 1 depth 1 seed 4
ok "same seed, same output" cmp "$TMP/a" "$TMP/b"
ok "other seed, other output" test "$(cat "$TMP/a")" != "$(cat "$TMP/c")"

# The nine rows of EXT-52 as 0.3.37 printed them, before the new rows. Valid only before 0.3.62:
# since then a repeated game position counts as a draw later (DRW-01), which changes the games but not bench.
v="$(sice --version | sed -nE 's/^SiCE ([0-9]+)\.([0-9]+)\.([0-9]+).*/\1 \2 \3/p')"
# shellcheck disable=SC2086
if [ -n "$v" ] && [ "$(printf '%d%03d%03d' $v)" -lt 3062 ] && [ "$(nodes "$(sice bench)")" = 4491014 ]; then
    eq "the first nine rows are unchanged" "$(grep -v '^info string' "$TMP/a" | sed -n 2,10p | sed -E 's/ +/ /g')" "Average game length (plies) 112.4 113.8
Draw rate (%) 15.0 10.0
Captures per 100 plies 19.7 15.6
Exchanges (recaptures) per 100 plies 6.2 3.5
Checks per 100 plies 8.1 6.3
Pawn storm moves per 100 plies 3.6 3.6
Sacrifices (SEE < 0) per 100 plies 3.2 7.1
Castled (% of sides) 57.5 35.0
Average castling move 14.8 16.0"
else skip "first nine rows against 0.3.37: the search has changed since"; fi

py "$TMP" <<'P'
import sys
from uciclient import *
NEW = [r"Wins with a sacrifice \(%\)", r"Early sacs \(by move (\d+), % of sac wins\)", r"Short wins \(up to (\d+) moves, %\)",
       r"Bad draws \(% of draws\)", r"Average length of won games \(moves\)"]
VALUE = r"(-|\d+\.\d)"
dashes = 0
for name, games in (("a", 20), ("c", 20), ("d", 1), ("e", 8), ("f", 1)):
    rows = [l for l in open(f"{sys.argv[1]}/{name}").read().splitlines() if not l.startswith("info string")]
    what = f"run {name}, {games} games"
    m = [re.match(rf"^{p} +{VALUE} +{VALUE}$", l) for p, l in zip(NEW, rows[10:15])]
    if not check(f"{what}: five new rows with two values after the nine old ones", len(m) == 5 and all(m) and rows[15].startswith(f"{games} self-play"), rows[10:]) and not all(m):
        continue
    sac, early, short, bad, length = ([None if x == "-" else float(x) for x in r.groups()[-2:]] for r in m)
    dashes += sum(r.groups()[-2:].count("-") for r in m)
    check(f"{what}: percentages from 0 to 100", all(x is None or 0 <= x <= 100 for r in (sac, early, short, bad) for x in r), (sac, early, short, bad))
    plies, draw = ([float(x) for x in rows[i].split()[-2:]] for i in (1, 2))
    draws = [round(games * x / 100) for x in draw]; wins = [games - x for x in draws]
    share = lambda x, n: x is None if n == 0 else x is not None and abs(x - 100 * round(x * n / 100) / n) < 0.051
    sacs = [round((sac[i] or 0) * wins[i] / 100) for i in (0, 1)]
    for i, side in enumerate(("default", "tal")):
        check(f"{what}, {side}: shares fit {wins[i]} wins, {sacs[i]} with a sacrifice, {draws[i]} draws; - without games to count",
              share(sac[i], wins[i]) and share(early[i], sacs[i]) and share(short[i], wins[i]) and share(bad[i], 2 * draws[i]) and (length[i] is None) == (wins[i] == 0),
              (sac[i], early[i], short[i], bad[i], length[i]))
        if draws[i] == 0:   # all games won: the average length must fit the first row, with the 6 opening plies
            check(f"{what}, {side}: length of won games is that of all games", abs(length[i] - (plies[i] + 6) / 2) <= 0.11, (length[i], plies[i]))
    # Limits: mean of all won games of both runs in plies, rounded to a whole ply (.5 up), L is half of it, rounded down.
    # The table is rounded to 0.1 moves, so the mean may be up to 0.1 plies away.
    n = sum(wins); mean = sum((length[i] or 0) * wins[i] for i in (0, 1)) / n
    limits = {(max(L // 2, 10), min(max(L - 15, 30), 95)) for L in (int(2 * mean + d + 0.5) // 2 for d in (-0.1, 0, 0.1))}
    got = (int(m[1][1]), int(m[2][1]))
    check(f"{what}: limits for early and short from a mean of {2 * mean:.1f} plies", got in {((p + 1) // 2, s) for p, s in limits}, got)
check("a - occurs in the runs", dashes > 0, dashes)
P
finish
