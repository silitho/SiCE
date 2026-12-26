#!/bin/bash
# EXT-74 fortress detection in analysis (FR-172), second rule since 0.3.66 (ME-315)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-74"
eq "bench unchanged with the option" "$(nodes "$(sice --option "Detect Fortress=true" bench)")" "$BENCH_NODES"
py "$SYZYGY" <<'P'
import sys
from uciclient import *
CHAIN = "fen 4k3/8/1p1p1p1p/pPpPpPpP/P1P1P1P1/8/8/R3K3 w - - 0 1"
BISHOP = "fen 4k3/3b4/1p1p1p1p/pPpPpPpP/P1P1P1P1/8/8/R3K2R w - - 0 1"
ROOK_G = "fen 6k1/5p2/6r1/8/6PK/8/8/3Q4 w - - 0 1"
ROOK_E = "fen 6k1/5p2/4r3/8/6PK/8/8/3Q4 w - - 0 1"
LEVER = "fen 4k3/8/1p1p1p1p/pPpPp1pP/P1P1P1P1/8/5P2/R3K3 w - - 0 1"
PLAY = "fen 8/5pk1/6pp/6q1/8/4R2P/5PP1/6K1 b - - 0 1"    # queen against rook, pawns still move
WON = "fen 8/pp3k2/8/3p4/3P4/2B2K2/PP6/8 w - - 0 1"
LUCENA = "fen 1K1k4/1P6/8/8/8/8/r7/2R5 w - - 0 1"
# drawn, 4 pieces; which of them look like a fortress to the search depends on the version
DRAWN = [f"fen {b} w - - 0 1" for b in ("8/8/8/4k3/8/8/1b6/4K2R", "8/8/8/4k3/8/8/1n6/4K2R", "7k/8/5b2/8/8/4K3/8/R7", "8/2k5/2b5/8/8/4K3/8/6R1",
                                        "k7/1b6/8/8/3K4/8/8/6R1", "8/8/3k4/3n4/8/3K4/8/R7", "7k/6b1/8/6K1/8/8/8/R7", "8/8/2kb4/8/3K4/8/8/7R")]
FOUND = re.compile(r"^info string possible fortress: score almost unchanged from depth (\d+) to (\d+), the advantage may not be winnable$")
BACK = re.compile(r"^info string possible fortress withdrawn: score changed at depth (\d+)$")
ON = {"Detect Fortress": "true", "UCI_AnalyseMode": "true"}

def run(pos, go, options=ON, timeout=120):
    """Every search in a new process: (bestmove, messages, score and main line of the finished iterations, last nodes)"""
    e = Engine(options); _, best, ls = e.go(pos, go, timeout)
    if best is None: e.p.kill()
    else: e.quit()
    return best, *read(ls)

def read(ls):
    scores, nodes = {}, None
    for l in ls:
        m = re.match(r"^info depth (\d+) .*\bscore (cp|mate) (-?\d+) (\w+)", l)
        if m and m[4] not in ("lowerbound", "upperbound"):
            scores[int(m[1])] = (m[2], int(m[3]), l.split(" pv ")[1].split() if " pv " in l else []); nodes = re.search(r" nodes (\d+)", l)[1]
    return [l for l in ls if "fortress" in l], scores, nodes

def irreversible(pos, white, line):
    """Captures and pawn moves of one side in this line (a capturing pawn counts once)"""
    rows, stm = pos.split()[1:3]; board, n = {}, 0
    for y, row in zip("87654321", rows.split("/")):
        for x, c in zip("abcdefgh", re.sub(r"\d", lambda m: "." * int(m[0]), row)):
            if c != ".": board[x + y] = c
    for i, move in enumerate(line):
        a, b = move[:2], move[2:4]; c = board.pop(a)
        if ((stm == "w") == (i % 2 == 0)) == white and (b in board or c in "Pp"): n += 1
        if c in "Pp" and a[0] != b[0] and b not in board: del board[b[0] + a[1]]    # en passant
        if c in "Kk" and abs(ord(a[0]) - ord(b[0])) == 2:    # castling
            board[("f" if b[0] == "g" else "d") + a[1]] = board.pop(("h" if b[0] == "g" else "a") + a[1])
        board[b] = move[4:].upper() if c == "P" and move[4:] else move[4:] or c
    return n

def expected(pos, scores):
    """The messages that the two rules of the SPEC give for these iterations"""
    rows, stm = pos.split()[1:3]
    def flat(last, count, margin):
        v = [x[2] for x in last]
        return len(v) == count and all(x[1] == "cp" for x in last) and min(map(abs, v)) >= 100 and (min(v) > 0) == (max(v) > 0) and max(v) - min(v) <= margin(min(map(abs, v)))
    def quiet(last):
        white = (last[0][2] > 0) == (stm == "w")
        return ("P" if white else "p") in rows and all(irreversible(pos, white, x[3]) <= 1 for x in last)
    out, seen, at = [], [], None
    for d in sorted(scores):
        kind, s, line = scores[d]
        if at is not None:
            if kind == "cp" and (abs(s - at) <= 20 or abs(s - at) <= abs(at) // 10): continue
            out.append(("back", d)); at, seen = None, []
        seen.append((d, kind, s, line))
        if d < 20: continue
        if flat(seen[-12:], 12, lambda low: 10): first = seen[-12][0]
        elif flat(seen[-10:], 10, lambda low: max(10, low * 5 // 100)) and quiet(seen[-10:]): first = seen[-10][0]
        else: continue
        out.append(("found", first, d)); at = s
    return out

def parsed(messages):
    return [("found", int(m[1]), int(m[2])) if (m := FOUND.match(l)) else ("back", int(m[1])) if (m := BACK.match(l)) else ("?", l) for l in messages]

e = Engine(std=False); e.send("uci"); _, _, ls = e.wait("^uciok"); e.quit()
check("option", "option name Detect Fortress type check default false" in ls)

QUIET = {**ON, "Bitbases": "false"}    # the bitbases are computed in the background, with them the search differs from run to run
for name, pos, go, n, options in (("closed pawn chain", CHAIN, "depth 26", 1, ON), ("chain with a bishop, two rooks against it", BISHOP, "depth 26", 1, ON),
                                  ("queen against rook on g6", ROOK_G, "depth 26", 1, QUIET), ("queen against rook on e6", ROOK_E, "depth 30", 1, QUIET),
                                  ("won bishop ending", WON, "depth 26", 0, ON), ("Lucena position", LUCENA, "depth 20", 0, ON)):
    best, msg, scores, _ = run(pos, go, options)
    check(f"{name}, go {go}: {n} message(s)", best and len(msg) == n, msg)
    check(f"{name}: text and depths as the scores demand", parsed(msg) == expected(pos, scores), (parsed(msg), expected(pos, scores)))
_, msg, scores, _ = run(PLAY, "depth 26", QUIET); p = parsed(msg)
check("even score, but captures and pawn moves in the main line: as the rules demand", len(scores) == 26 and p == expected(PLAY, scores), (p, expected(PLAY, scores)))
best, msg, scores, _ = run(LEVER, "depth 36", timeout=300); p = parsed(msg)
check("pawn lever, go depth 36: message, later withdrawn", best and [x[0] for x in p[:2]] == ["found", "back"], msg)
check("pawn lever: depths as the scores demand", p == expected(LEVER, scores), (p, expected(LEVER, scores)))

section = "only in analysis"
_, msg, _, _ = run(CHAIN, "depth 26", {"Detect Fortress": "true"}); check(f"{section}: go depth without UCI_AnalyseMode", not msg, msg)
_, msg, _, _ = run(CHAIN, "wtime 20000 btime 20000", {"Detect Fortress": "true"}); check(f"{section}: go with a clock", not msg, msg)
e = Engine({"Detect Fortress": "true"}); e.send("position " + CHAIN); e.send("go infinite")
_, l, _ = e.wait("possible fortress", 30); check(f"{section}: go infinite gives the message", l and FOUND.match(l), l)
e.send("stop"); e.wait("^bestmove", 5); e.quit()

for name, pos in (("closed pawn chain", CHAIN), ("chain with a bishop, two rooks against it", BISHOP), ("queen against rook on g6", ROOK_G)):
    a = run(pos, "depth 26", QUIET); b = run(pos, "depth 26", {**QUIET, "Detect Fortress": "false"})
    check(f"{name}: same nodes, scores and bestmove without the option", a[0] == b[0] and a[2:] == b[2:], (a[0], b[0], a[3], b[3]))
    check(f"{name}: message as the scores demand, none without the option", parsed(a[1]) == expected(pos, a[2]) and not b[1], (a[1], b[1]))

# The hash knows the position with depth 26 from the first search: only later iterations count.
e = Engine(ON); e.go(CHAIN, "depth 26"); _, _, ls = e.go(CHAIN, "depth 26"); check("same search again: no message", not read(ls)[0], read(ls)[0])
_, _, ls = e.go(CHAIN, "depth 45", 120); p = parsed(read(ls)[0]); check("deeper: message, only with depths above 26", len(p) == 1 and p[0][0] == "found" and p[0][1] > 26, p); e.quit()

# Known results. Without tables the drawn ending gives the message, so its absence means something.
KRKB = None
for pos in DRAWN:
    _, msg, _, _ = run(pos, "depth 26", {**ON, "Bitbases": "false"})
    if len(msg) == 1: KRKB = pos; break
if KRKB: check("drawn ending without tables: message", True, KRKB)
else: skip("drawn ending without tables: none of the positions gives a message, so the next checks only show that there is none")
KRKB = KRKB or DRAWN[0]
e = Engine(ON); e.go(KRKB, "movetime 200")
for _ in range(30):   # the bitbases are ready as soon as the score is that of a draw
    time.sleep(1); e.send("ucinewgame"); _, _, ls = e.go(KRKB, "depth 8")
    if read(ls)[1].get(8, ("", 999))[1] == 0: break
e.send("ucinewgame"); _, _, ls = e.go(KRKB, "depth 26"); check("the same ending with the bitbases: no message", not read(ls)[0], read(ls)[0]); e.quit()
if sys.argv[1]:
    _, msg, _, _ = run(KRKB, "depth 26", {**ON, "Bitbases": "false", "SyzygyPath": sys.argv[1]}); check("the same ending with Syzygy: no message", not msg, msg)
else:
    skip("Syzygy: no tables (set SICE_SYZYGY_PATH or tests/local.env)")

e = Engine({**ON, "Use MCTS": "true"}); e.send("position " + CHAIN); e.send("go infinite"); time.sleep(5); e.send("stop")
_, l, ls = e.wait("^bestmove", 10); check("Use MCTS, 5 s: no message", l and not any("fortress" in x for x in ls)); e.quit()

O = ("--option", "Detect Fortress=true")
e = Engine(std=False, args=O); e.send(CHAIN); e.send("analyze"); _, l, _ = e.wait("possible fortress", 30)
check("console analyze: message without info string", l and re.match(r"^\s*possible fortress: score almost unchanged from depth \d+ to \d+, the advantage may not be winnable$", l), l)
e.send("exit"); e.quit()
e = Engine(std=False, args=O); e.send("xboard"); e.send("protover 2"); e.wait("done=1", 5)
e.send("post"); e.send("setboard " + CHAIN[4:]); e.send("analyze")
_, l, ls = e.wait(r"^ *26 +-?\d+ +\d+ +\d+ ", 30); check("XBoard analyze to depth 26: no message", l and not any("fortress" in x for x in ls), l); e.send("exit"); e.quit()
P
finish
