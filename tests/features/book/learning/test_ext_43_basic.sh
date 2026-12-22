#!/bin/bash
# EXT-43 book learning
. "$(dirname "${BASH_SOURCE[0]}")/../../../lib/common.sh"

section "EXT-43"
export DATA
py "$TMP" <<'P'
import os, sys
from uciclient import *
f = sys.argv[1] + "/t.lrn"
def game(learn, searches=2):
    e = Engine({"OwnBook": "true", "MainBookFile": os.environ["DATA"] + "/book_e4.bin", "BookLearning": learn, "BookLearnFile": f})
    moves = "e2e4 e7e5"
    first = e.go("startpos", "movetime 100")[1]
    for _ in range(searches):
        m = e.go("startpos moves " + moves, "movetime 150")[1]
        moves += " " + m
        # any legal answer of Black
        e.send("position startpos moves " + moves); e.send("divide 1"); _, _, l = e.wait("^Nodes: ")
        moves += " " + [x.split(":")[0] for x in l if re.match(r"^[a-h][1-8][a-h][1-8]", x)][0]
    e.send("ucinewgame"); e.ready(); e.quit()
    return first
check("BookLearning false: no file", game("false") == "e2e4" and not os.path.exists(f))
game("true")   # the SPEC asks for two searches after the book, then ucinewgame
rows = [l.split() for l in open(f)] if os.path.exists(f) else []
check("two searches: one line for the one book move, count 1", len(rows) == 1 and len(rows[0]) == 4 and rows[0][3] == "1", rows)
if not rows:
    game("true", 3); rows = [l.split() for l in open(f)] if os.path.exists(f) else []
    check("three searches: one line, count 1", len(rows) == 1 and rows[0][3] == "1", rows)
check("key of the start position", bool(rows) and rows[0][0].lower().endswith("463b96181691fc9c"))
before = open(f).read() if rows else None
game("false"); check("BookLearning false: file unchanged", rows and open(f).read() == before)
P
finish
