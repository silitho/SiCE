#!/bin/bash
# EXT-05 staged move generation, seen from outside: no legal move is missing, none comes twice
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-05  root: every legal move once"
py "$DATA/perft_positions.epd" <<'P'
import sys
from uciclient import *
e = Engine({"MultiPV": 256})
for l in open(sys.argv[1]):
    if l.startswith("#") or ";" not in l: continue
    fen, n = l.split(";")[:2]
    c960 = not set(fen.split()[2]) <= set("KQkq-")
    e.option("UCI_Chess960", "true" if c960 else "false")
    _, _, ls = e.go("fen " + fen, "depth 2")
    moves = [i.split(" pv ")[1].split()[0] for i in infos(ls) if value(i, "depth") == "2"]
    check("all moves of " + fen.split()[0][:30], len(moves) == len(set(moves)) == int(n), f"{len(moves)} lines, {len(set(moves))} moves, legal {n}")
e.quit()
P

section "EXT-05  inside the tree: the only legal reply is found"
# After the check there is exactly one legal reply. A search that misses it takes the check for mate.
py <<'P'
from uciclient import *
rows = [
    ("capture by the king", "rnb1kbnr/p4ppp/8/1pPpp3/P6q/3PPN2/2P2PPP/RNBQKB1R b KQkq - 0 7", "h4f2"),
    ("capture by the king", "rnb1k1nr/p3bppp/8/1pPpp3/P5Pq/3PPN2/2P2P1P/RNBQKB1R b KQkq - 0 8", "h4f2"),
    ("capture by the king", "rn2k1nr/p3bppp/8/1pPpp3/P2N2bq/3PP3/2P2P1P/RNBQKB1R b KQkq - 1 9", "h4f2"),
    ("move of the king", "B2k4/5R2/1N4pn/p1b1p3/4b1P1/prPPP3/5P1N/2BQ1K2 w - - 1 31", "f7d7"),
    ("move of the king", "1nN3R1/2k5/6p1/pB2p3/1P3QP1/B2PP3/7N/4K3 w - - 1 49", "f4e5"),
    ("move of the king", "2N3R1/1k6/n7/pB2p1p1/1P4P1/B2PP3/5K1N/2Q5 w - - 4 52", "c1c6"),
    ("move of a piece", "1nN3R1/2k5/6p1/pB2p3/1P3QP1/B2PP3/7N/4K3 w - - 1 49", "f4f7"),
    ("move of a piece", "1nN3R1/2k5/8/pB2p1p1/1P4P1/B2PP3/7N/4KQ2 w - - 0 50", "f1f7"),
    ("move of a piece", "k1N3R1/8/n7/pBQ1p1p1/1P4P1/B2PP3/5K1N/8 w - - 6 53", "c8d6"),
    ("capture by a piece", "2Q1R3/4b3/1p6/1kp2pP1/p2r2P1/2PP2K1/1P1BB3/1n3R2 w - - 3 40", "c3c4"),
    ("capture by a piece", "2Q4R/4b3/1p6/1kp2pP1/p4rP1/2PP2K1/1P1BB3/1n3R2 w - - 5 41", "c3c4"),
    ("capture by a piece", "2Q4R/4b3/1p6/1kp2pP1/p2r2PK/2PP4/1P1BB3/1n3R2 w - - 7 42", "c3c4"),
    ("move of a pawn", "1rbqkbnr/pppp1ppp/4p3/2n2P2/8/PP5P/2PPP1P1/RNBQKBNR b KQk - 0 5", "d8h4"),
    ("move of a pawn", "r1bqkbnr/pppp1ppp/n7/4p3/1P3P2/N7/P1PPP1PP/1RBQKBNR b Kkq - 1 5", "d8h4"),
    ("move of a pawn", "r1b1kbnr/pp1pqppp/n1p5/4p3/1P3P2/N2P4/P1PBP1PP/1R1QKBNR b Kkq - 2 7", "e7h4"),
    ("capture by a pawn", "r3q3/5Qr1/2n1p3/6k1/2N1P1P1/PP1P1P2/5R2/b2KBBNR w - - 9 42", "f7f5"),
    ("capture by a pawn", "6Q1/5r2/1N2pk2/n7/r2PP1P1/PPb2P2/R7/3KBBNR w - - 9 48", "b6d5"),
    ("capture by a pawn", "6Q1/1n3r2/1N2pk2/8/r2PP1P1/PPb2P2/R3N3/3KBB1R w - - 11 49", "b6d5"),
    ("en passant", "2b1kbnr/1p2pp2/1r1p3p/pNpPP1pP/2P1K3/q5PN/P4P2/R3nB1R b k - 0 22", "f7f5"),
    ("promotion", "8/r1Pk1K2/2np3b/1R2P1qP/p5p1/B4NP1/8/8 b - - 2 83", "c6d8"),
]
e = Engine()
for kind in dict.fromkeys(r[0] for r in rows):
    bad = []
    for k, fen, move in rows:
        if k != kind: continue
        for d in (1, 2, 5):
            e.send("ucinewgame"); _, _, ls = e.go("fen " + fen, f"depth {d} searchmoves {move}")
            s = infos(ls)[-1]
            if re.search(r"score mate 1\b", s) or move != s.split(" pv ")[1].split()[0]: bad.append(f"{fen} {move}: {s[:60]}")
    check("reply: " + kind, not bad, "; ".join(bad[:2]))
# the check itself: here there is no reply
_, _, ls = e.go(B1, "depth 5 searchmoves a1a8"); check("real mate is reported as mate 1", re.search(r"score mate 1\b", infos(ls)[-1]))
e.quit()
P
skip "speed compared with the version before: that version is not in the repository"
finish
