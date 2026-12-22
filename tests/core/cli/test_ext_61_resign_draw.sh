#!/bin/bash
# EXT-61 resigning and draw offers
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
NOQUEEN="rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
LOCKED="4k3/8/p1p1p1p1/P1P1P1P1/8/8/8/4K3 w - -"      # nobody can break through; with FiftyMoveDistance 5 the score is 0
count() { printf '%s\n' "$1" | grep -Ec -- "$2"; }
o() { local a=(); while [ "$1" != -- ]; do a+=(--option "$1"); shift; done; shift; printf '%s\n' "$@" | sice "${a[@]}" 2>&1; }

section "EXT-61 options"
out="$(uci)"
has "Can resign" "$out" '^option name Can resign type check default false$'
has "Resign threshold" "$out" '^option name Resign threshold type spin default 700 min 100 max 10000$'

section "EXT-61 resigning, console"
M=("level depth 6" "fen $NOQUEEN" e2e4 d2d4 g1f3)
out="$(o "Can resign=true" "Resign threshold=100" -- "${M[@]}")"
has "resigns" "$out" '^SiCE resigns\. Result: 1-0'
eq "only after the third search" "$(count "$out" '^SiCE plays:')" 2
eq "Can resign false: never" "$(count "$(o "Can resign=false" "Resign threshold=100" -- "${M[@]}" b1c3 f1e2)" 'resigns')" 0
eq "threshold 10000: not reached" "$(count "$(o "Can resign=true" "Resign threshold=10000" -- "${M[@]}" b1c3 f1e2)" 'resigns')" 0
eq "even position: no" "$(count "$(o "Can resign=true" "Resign threshold=100" "RandomSeed=1" -- "level depth 6" new e2e4 d2d4 b1c3 g1f3)" 'resigns')" 0

section "EXT-61 answer to a draw offer, console"
has "start position, score > 0, Contempt 0: declined" "$(con new "level depth 6" go draw)" '^SiCE declines the draw'
out="$(con "level depth 6" "fen $NOQUEEN" e2e4 draw)"
hasnt "queen down: not declined" "$out" 'declines the draw'
has "queen down: game ends as a draw" "$out" 'Result: 1/2-1/2'
out="$(o "Contempt=-300" -- new "level depth 6" go draw)"
has "Contempt -300, start position: accepted" "$out" 'Result: 1/2-1/2'

section "EXT-61 own draw offer, console"
G=(); for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do G+=(go); done
out="$(o FiftyMoveDistance=5 -- "level depth 14" force "fen $LOCKED 0 45" "${G[@]}")"
eq "after move 40 with five scores near 0: one offer in 18 half moves" "$(count "$out" '^SiCE offers a draw \(type draw to accept\)')" 1
before="$(printf '%s\n' "$out" | sed '/^SiCE offers a draw/q' | grep -c '^SiCE plays:')"
ok "not before the fifth search ($before)" test "$before" -ge 4
eq "before move 40: no offer" "$(count "$(o FiftyMoveDistance=5 -- "level depth 14" force "fen $LOCKED 0 10" "${G[@]}")" 'offers a draw')" 0
out="$(o FiftyMoveDistance=5 -- "level depth 14" force "fen $LOCKED 0 45" go go go go go go draw)"
has "SiCE accepts after its own offer" "$out" 'Result: 1/2-1/2'

section "EXT-61 XBoard"
py <<'P'
from uciclient import *
NOQUEEN = "rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
LOCKED = "4k3/8/p1p1p1p1/P1P1P1P1/8/8/8/4K3 w - - 0 45"
END = "^(resign|offer draw|1/2-1/2.*)$"

def start(*options, fen=None, sd=6):
    a = []
    for o in options: a += ["--option", o]
    e = Engine(args=a, std=False)
    e.send("xboard"); e.send("protover 2"); e.wait("^feature done=1", 5); e.send("new")
    if fen: e.send("force"); e.send("setboard " + fen)
    e.send(f"sd {sd}")
    return e

def after(e):
    """what SiCE says apart from its moves until everything is processed"""
    e.send("ping 1"); _, _, ls = e.wait("^pong 1$", 5)
    return [l for l in ls if re.match(END, l)]

def queen_down(*options, moves=("e2e4", "d2d4", "g1f3")):
    e = start(*options, fen=NOQUEEN); n = 0; said = []
    e.send("usermove " + moves[0]); e.send("go")
    for i in range(len(moves)):
        _, l, _ = e.wait("^(move |resign$)", 20)
        if l == "resign": said.append(l); break
        n += 1
        if i + 1 < len(moves): e.send("usermove " + moves[i + 1])
    return e, n, said + after(e)

e, n, said = queen_down("Can resign=true", "Resign threshold=100")
check("resign after the third search", "resign" in said and 2 <= n <= 3, f"{n} moves, {said}"); e.quit()
e, n, said = queen_down("Can resign=false", "Resign threshold=100")
check("Can resign false: never", n == 3 and "resign" not in said, f"{n} moves, {said}"); e.quit()

e, n, said = queen_down("Can resign=false", moves=("e2e4",)); e.send("draw"); r = after(e)
check("draw with a queen less: accepted", n == 1 and r, r); e.quit()
e = start(); e.send("force"); e.send("go"); l = e.wait("^move ", 20)[1]; e.send("draw"); r = after(e)
check("draw in the start position: not accepted", l and not r, r); e.quit()

e = start("FiftyMoveDistance=5", fen=LOCKED, sd=14); offers = 0
for i in range(8):
    e.send("go"); _, l, ls = e.wait("^move ", 20); e.send("force")
    offers += sum(x == "offer draw" for x in ls + after(e))
check("offer draw after move 40 with scores near 0: once in 8 half moves", offers == 1, offers); e.quit()

# The XBoard protocol sends 0 or 1 for options of type check
e = start(); e.send("option Can resign=1"); e.send("ping 1"); _, _, ls = e.wait("^pong 1$", 5)
check("option Can resign=1 is accepted", not any("error" in l.lower() for l in ls), ls); e.quit()
P

section "EXT-61 UCI: no effect"
out="$(uci "setoption name Can resign value true" "setoption name Resign threshold value 100" "position fen rnb1kbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1" "go depth 6")"
hasnt "no resignation" "$(printf '%s\n' "$out" | sed '1,/^uciok/d')" 'resign'
has "bestmove" "$out" '^bestmove [a-h]'
finish
