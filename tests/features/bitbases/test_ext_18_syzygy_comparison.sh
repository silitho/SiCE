#!/bin/bash
# EXT-18 the built-in bitbases agree with the Syzygy WDL tables: samples of all material up to 4 pieces
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-18 comparison with Syzygy"
need_syzygy "EXT-18" || finish
py "$SYZYGY" "${1:-10}" <<'P'
import itertools
import random
import sys
from uciclient import *
PATH, N = sys.argv[1], int(sys.argv[2])            # N positions for each material and side to move
rnd = random.Random(18)
STEP = {"N": [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)],
        "R": [(1, 0), (-1, 0), (0, 1), (0, -1)], "B": [(1, 1), (1, -1), (-1, 1), (-1, -1)]}
STEP["Q"] = STEP["K"] = STEP["R"] + STEP["B"]

def attacked(board, target, white):
    """is the square attacked by a piece of this colour?"""
    for (f, r), p in board.items():
        if p.isupper() != white: continue
        k = p.upper()
        if k == "P":
            if target[1] - r == (1 if white else -1) and abs(target[0] - f) == 1: return True
            continue
        for df, dr in STEP[k]:
            x, y = f + df, r + dr
            while 0 <= x < 8 and 0 <= y < 8:
                if (x, y) == target: return True
                if k in "NK" or (x, y) in board: break
                x, y = x + df, y + dr
    return False

def sample(pieces, white):
    while True:
        sq = rnd.sample([(f, r) for f in range(8) for r in range(8)], len(pieces))
        if any(p in "Pp" and r in (0, 7) for p, (f, r) in zip(pieces, sq)): continue
        board = dict(zip(sq, pieces))
        if attacked(board, sq[pieces.index("k" if white else "K")], white): continue      # also adjacent kings
        rows = []
        for r in range(7, -1, -1):
            row = "".join(board.get((f, r), "1") for f in range(8))
            rows.append(re.sub("1+", lambda m: str(len(m[0])), row))
        return "/".join(rows) + (" w" if white else " b") + " - - 0 1"

def result(e, fen):
    """1 win, 0 draw, -1 loss for the side to move, None if the search says nothing definite"""
    _, _, ls = e.go("fen " + fen, "depth 10", 20)
    ls = [l for l in ls if l.startswith("info depth") and " score " in l and "bound" not in l]
    if not ls: return None
    kind, v = re.search(r" score (cp|mate) (-?\d+)", ls[-1]).groups(); v = int(v)
    if kind == "mate": return 1 if v > 0 else -1        # mate 0: the side to move is mated
    return 0 if v == 0 else 1 if v > 700 else -1 if v < -700 else None

sets = [""] + list("QRBNP") + ["".join(x) for x in itertools.combinations_with_replacement("QRBNP", 2)]
mats = [(w, b) for w in sets for b in sets if 1 <= len(w) + len(b) <= 2]
fens = {m: [sample(["K"] + list(m[0]) + ["k"] + list(m[1].lower()), i % 2 == 0) for i in range(2 * N)] for m in mats}
count = {1: 0, 0: 0, -1: 0}; wrong = []; unclear = []; todo = queue.Queue()
for m in sorted(mats, key=lambda m: -(m[0] + m[1]).count("P")): todo.put(m)      # tables with pawns take longest

def work():
    syz = Engine({"SyzygyPath": PATH, "Bitbases": "false"}); bit = Engine({"Bitbases": "true"})
    while True:
        try: m = todo.get_nowait()
        except queue.Empty: break
        for fen in fens[m]:
            want = result(syz, fen)
            if want is None: unclear.append(fen); continue
            got = result(bit, fen)
            end = time.perf_counter() + (180 if len(wrong) < 3 else 0)     # computed in the background; KPPvK needs all tables after a promotion
            while got != want and time.perf_counter() < end:
                time.sleep(0.2); bit.send("setoption name Clear Hash"); got = result(bit, fen)
            count[want] += 1
            if got != want: wrong.append(f"{fen}: {got} instead of {want}")
    syz.quit(); bit.quit()

threads = [threading.Thread(target=work) for _ in range(min(4, os.cpu_count() or 1))]
for t in threads: t.start()
for t in threads: t.join()
total = sum(count.values())
check(f"{len(mats)} kinds of material, {total} positions agree", total == 2 * N * len(mats) and not wrong, f"{count[1]} won, {count[0]} drawn, {count[-1]} lost")
check("Syzygy gives a definite result for every position", not unclear, unclear[:3])
for x in wrong[:10]: print(x)
P
finish
