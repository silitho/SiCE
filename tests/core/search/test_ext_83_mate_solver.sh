#!/bin/bash
# EXT-83 go mate <n>: the mate solver (FR-165). Every solution is played through on the board of the engine.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-83"
py "$DATA/wac.epd" <<'P'
import sys
from uciclient import *
START = "startpos"; B3 = "fen R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1"; B6 = "fen 7k/8/5K2/8/8/8/8/R7 w - - 0 1"
STAIR = "fen kbK5/pp6/1P6/8/8/8/8/R7 w - - 0 1"; LOYD = "fen n1rb4/1p3p1p/1p6/1R5K/8/p3p1PN/1PP1R3/N6k w - - 0 1"
e = Engine({"Hash": 64}); test = Engine()

def mate(pos, go, engine=e, timeout=120):
    """(ms, bestmove, last info line with a score, score mate or None, pv, all lines)"""
    ms, move, ls = engine.go(pos, go, timeout)
    last = [x for x in ls if x.startswith("info ") and " score " in x]; last = last[-1] if last else ""
    m = re.search(r" score mate (-?\d+)", last)
    return ms, move, last, int(m[1]) if m else None, last.split(" pv ")[1].split() if " pv " in last else [], ls
def told(ls, text): return any(re.match("^info string " + text + "$", x) for x in ls)
def ends_in_mate(pos, pv):
    """all moves are legal and the side to move is mated at the end"""
    p = pos + (" moves " if " moves " not in pos else " ")
    for i in range(len(pv)):
        test.send("position " + p + " ".join(pv[:i]) if i else "position " + pos); test.send("divide 1"); test.ready()
        if not any(x.startswith(pv[i] + ":") for x in test.log[-300:]): return False
        test.log.clear()
    ls = test.go(p + " ".join(pv), "depth 1")[2]
    return any("score mate 0" in x for x in ls)
def solved(name, pos, go, k, move=None, engine=e):
    ms, bm, last, got, pv, ls = mate(pos, go, engine)
    check(f"{name}, go {go}: mate in {k}", got == k and (move is None or bm == move), f"{bm}, {last[:90]}")
    check(f"{name}: depth {2 * k - 1}, complete solution, last position is mate",
          value(last, "depth") == str(2 * k - 1) and len(pv) == 2 * k - 1 and pv[0] == bm and ends_in_mate(pos, pv), " ".join(pv))
def none(name, pos, n, go=None):
    ms, bm, last, got, pv, ls = mate(pos, go or f"mate {n}")
    check(f"{name}, go {go or f'mate {n}'}: no mate in {n}, then a move", told(ls, f"no mate in {n}") and bm not in (None, "0000"), bm)

solved("B1", B1, "mate 3", 1, "a1a8")
solved("B6", B6, "mate 2", 2)
none("B6", B6, 1)
solved("rook sacrifice", STAIR, "mate 2", 2, "a1a6")
solved("Loyd", LOYD, "mate 5", 5, "b2b4")
none("start position", START, 3)
solved("B6 with 97 half moves", B6.replace("- 0 1", "- 97 90"), "mate 2", 2)
none("B6 with 98 half moves", B6.replace("- 0 1", "- 98 90"), 2)
_, bm, last, got, _, _ = mate(B3, "mate 3"); check("B3 (already mate): score mate 0, bestmove 0000", got == 0 and bm == "0000", last)
ms, bm, _, _, _, ls = mate(START, "mate 20 movetime 1000")
check("start position, mate 20 movetime 1000: stopped after 1000 ms", ms and 950 <= ms <= 1050 and any(x.startswith("info string mate search stopped") for x in ls), f"{ms:.0f} ms")
check("a legal move all the same", bm not in (None, "0000"), bm)
check("progress about every second", sum(bool(re.match(r"^info depth \d+ nodes \d+ nps \d+ .*time \d+", x)) for x in mate(START, "mate 20 movetime 3500")[5]) >= 2)
_, _, _, _, _, ls = mate(START, "mate 20 nodes 200000"); check("nodes ends the search", any(x.startswith("info string mate search stopped") for x in ls))

# limits of the argument and of the moves
solved("B1, mate 0 counts as 1", B1, "mate 0", 1, "a1a8")
solved("B6, mate 1000 counts as 64", B6, "mate 1000", 2)
_, _, _, got, _, ls = mate(B6, "mate 5 depth 1"); check("depth 1: only a mate in 1 counts", got != 2 or told(ls, r"no mate in \d+"), [x for x in ls if "string" in x])
_, bm, _, got, _, _ = mate(B6, "mate 4 searchmoves a1b1"); check("searchmoves: only this first move", bm == "a1b1", f"{bm}, mate {got}")

# MultiPV
e.option("MultiPV", 2)
_, _, _, _, _, ls = mate(B6, "mate 2"); two = [x for x in ls if " score mate 2 " in x and " pv " in x][-2:]
check("MultiPV 2: two lines with mate in 2 and different first moves", len({x.split(" pv ")[1].split()[0] for x in two}) == 2 and {value(x, "multipv") for x in two} == {"1", "2"})
check("MultiPV 2: both lines end in mate", all(ends_in_mate(B6, x.split(" pv ")[1].split()) for x in two))
e.option("MultiPV", 1)

# infinite and ponder wait, limited strength does not matter
e.ready(); e.send("position " + B6); e.send("go mate 2 infinite")
_, early, _ = e.wait("^bestmove", 1.5); e.send("stop"); _, l, _ = e.wait("^bestmove", 5)
check("infinite: bestmove only after stop", early is None and l, l)
e.send("position " + B6); e.send("go mate 2 ponder"); _, early, _ = e.wait("^bestmove", 1.5); e.send("ponderhit"); _, l, _ = e.wait("^bestmove", 5)
check("ponder: bestmove only after ponderhit", early is None and l, l)
weak = Engine({"UCI_LimitStrength": "true", "UCI_Elo": 1000}); solved("UCI_Elo 1000: B6", B6, "mate 2", 2, None, weak); weak.quit()
mcts = Engine({"Use MCTS": "true"}); solved("Use MCTS: B6", B6, "mate 2", 2, None, mcts); mcts.quit()

# many positions: every mate found is played through, and one move less is not enough
found = 0; bad = []
for line in open(sys.argv[1]):
    f = line.split(); pos = "fen " + " ".join(f[:4]) + " 0 1"
    _, bm, last, k, pv, ls = mate(pos, "mate 4 movetime 1000")
    if not k or k < 1 or k > 4 or any("shorter mate is not excluded" in x for x in ls) or any("search stopped" in x for x in ls): continue
    found += 1
    if len(pv) != 2 * k - 1 or not ends_in_mate(pos, pv): bad.append((pos, last)); continue
    if k > 1 and not told(mate(pos, f"mate {k - 1}")[5], f"no mate in {k - 1}"): bad.append((pos, "shorter", k))
    if found >= 40: break
check(f"{found} positions of WAC with a mate in up to 4: legal, ends in mate, not shorter", found >= 15 and not bad, bad[:2] or "")
e.quit(); test.quit()
P
finish
