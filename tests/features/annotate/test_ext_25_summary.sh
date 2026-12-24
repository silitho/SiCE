#!/bin/bash
# EXT-25 annotate: summary per side at the end of each game (FR-170)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-25  annotate: summary per side"
cat > "$TMP/g.pgn" <<'P'
[Event "mate"]
[Result "1-0"]

1. e4 e5 2. Qh5 Nc6 3. Bc4 Nf6 4. Qxf7# 1-0

[Event "only White moves"]
[Result "*"]

1. g4 *

[Event "no move"]
[Result "*"]

*

[Event "only Black moves"]
[SetUp "1"]
[FEN "6k1/5ppp/8/8/8/8/5PPP/R5K1 b - - 0 1"]
[Result "*"]

1... h6 *

[Event "many mistakes"]
[Result "0-1"]

1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 4. Bxc6 h5 5. Nxe5 dxc6 6. Qxh5 g6 7. Nxg6 Bg4 0-1

[Event "illegal first move"]
[Result "*"]

1. e5 *
P
# margin 1 marks every move with a loss, so the evaluations in the PGN give the average loss; margin 40 gives "?" as well.
# margin 200: "?" is a loss of 200 to 599 cp. In "many mistakes" 4... h5 and 5. Nxe5 lose a piece (350 to 480 cp) and 6. Qxh5
# loses more than 1000 cp, so both marks occur on every computer.
for margin in 1 40 200; do
    sice annotate "$TMP/g.pgn" "$TMP/o$margin.pgn" time 200 margin $margin > "$TMP/o$margin.txt" 2>&1
    eq "margin $margin: exit code" "$?" "0"
done
py "$TMP" <<'P'
import re, sys
from uciclient import *
SIDE = r"(?:avg loss \d+ cp, \d+ \?, \d+ \?\?|no moves)"
SUMMARY = rf"White: {SIDE} \| Black: {SIDE}"

def cp(comment):
    """Evaluation from White's side, limited to 1000 cp, mate included."""
    if "#" in comment:
        return -1000 if "-" in comment else 1000
    return max(-1000, min(1000, round(float(comment.split("/")[0]) * 100)))

for margin in (1, 40, 200):
    text = open(f"{sys.argv[1]}/o{margin}.pgn").read()
    log = open(f"{sys.argv[1]}/o{margin}.txt").read()
    games = [g for g in re.split(r"(?=^\[Event )", text, flags=re.M) if g.strip()]
    check(f"margin {margin}: 6 games written", len(games) == 6, len(games))
    seen = {}
    for n, g in enumerate(games, 1):
        name = re.search(r'\[Event "(.*?)"', g).group(1)
        what = f"margin {margin}, {name}"
        result = re.search(r'\[Result "(.*?)"', g).group(1)
        body = " ".join(re.sub(r"^\[.*\]$", "", g, flags=re.M).split())
        info = re.findall(rf"^info string annotate: game {n} (White: .*?)\s*$", log, re.M)
        marked = int(re.search(rf"^info string annotate: game {n} plies \d+ marked (\d+)", log, re.M).group(1))
        if name in ("no move", "illegal first move"):
            check(f"{what}: no summary", "White:" not in body and not info, (body, info))
            continue
        m = re.search(rf"\{{({SUMMARY})\}} {re.escape(result)}$", body)
        check(f"{what}: summary in the format of the SPEC directly before the result", m, body[-160:])
        if not m:
            continue
        check(f"{what}: same text as info string", info == [m.group(1)], (info, m.group(1)))
        total = sum(int(x) for x in re.findall(r"(\d+) \?", m.group(1)))
        check(f"{what}: sum of ? and ?? is marked", total == marked, (total, marked))
        # Own count from the game: move, mark, evaluation, variation whose last comment is the best line's evaluation
        black = ' b ' in (re.search(r'\[FEN "(.*?)"', g) or [""])[0]
        stats = {False: [0, 0, 0, 0], True: [0, 0, 0, 0]}  # moves, loss, ?, ??
        moves = re.findall(r"([A-Za-z][\w=+#-]*) (?:\$(\d) )?\{([^}]*)\}(?: \(([^)]*)\))?", body[:m.start()])
        for _, nag, played, line in moves:
            s = stats[black]
            s[0] += 1
            if line:
                loss = cp(re.findall(r"\{([^}]*)\}", line)[-1]) - cp(played)
                s[1] += max(0, -loss if black else loss)
            s[2] += nag == "2"
            s[3] += nag == "4"
            black = not black
        for side, key in (("White", False), ("Black", True)):
            got = re.search(rf"{side}: ({SIDE})", m.group(1)).group(1)
            k, loss, q, qq = stats[key]
            seen["?"] = seen.get("?", 0) + q
            seen["??"] = seen.get("??", 0) + qq
            if k == 0:
                check(f"{what}, {side}: no moves", got == "no moves", got)
            elif margin == 1:
                want = f"avg loss {(2 * loss + k) // (2 * k)} cp, {q} ?, {qq} ??"
                check(f"{what}, {side}: {want}", got == want, got)
            else:
                check(f"{what}, {side}: {q} ?, {qq} ??", got.endswith(f" cp, {q} ?, {qq} ??"), got)
    if margin == 200:
        check("both marks occur in the games", seen["?"] and seen["??"], seen)
P
finish
