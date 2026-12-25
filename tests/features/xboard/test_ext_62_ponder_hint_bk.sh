#!/bin/bash
# EXT-62 XBoard: draw=1, hard, easy, hint, bk
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-62 hint and bk"
# xb <book or -> <commands...>
xb() { local b="$1"; shift; if [ "$b" = - ]; then printf '%s\n' xboard "protover 2" "$@" | sice 2>&1
       else printf '%s\n' xboard "protover 2" "$@" | sice --book "$DATA/$b" 2>&1; fi; }
has "feature draw=1" "$(xb -)" '^feature .*draw=1'
out="$(xb - new force bk "ping 1")"
eq "bk without a book, then an empty line" "$(printf '%s\n' "$out" | sed -n '/no book moves/,$p')" " no book moves

pong 1"
out="$(xb book_e4_a3.bin new force bk "ping 1")"
has "bk: e2e4 90%" "$out" '^ e2e4 +90%$'
has "bk: a2a3 10%" "$out" '^ a2a3 +10%$'
eq "bk: empty line at the end" "$(printf '%s\n' "$out" | tail -2 | head -1)" ""
has "hint with a book move" "$(xb book_e4.bin new force hint "ping 1")" '^Hint: (e2e4|e4)$'

has "no source for a hint: no output" "$(xb - new hint "ping 1" | grep -c '^Hint')" '^0$'

section "EXT-23  result line without an own move (ME-402)"
# one <FEN> <result>: go in a finished position. BSD grep needs the braces escaped.
one() { out="$(xb - new force "setboard $1" go "ping 1")"
        has "go: $2" "$out" "^$(printf '%s' "$2" | sed 's/[{}]/\\&/g')\$"; hasnt "go: no move ($2)" "$out" '^move '; }
one "7k/6Q1/5K2/8/8/8/8/8 b - - 0 1" "1-0 {White mates}"
one "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1" "1/2-1/2 {Stalemate}"
one "8/8/8/8/8/8/k7/4K3 w - - 0 1" "1/2-1/2 {Insufficient material}"
one "4k3/8/8/8/8/8/8/R3K3 w - - 100 80" "1/2-1/2 {50 move rule}"
M="setboard 7k/8/5K2/8/8/8/8/6Q1 w - - 0 1"
out="$(xb - new force "$M" playother "usermove g1g7" "ping 1")"
has "mating move of the opponent: result" "$out" '^1-0 \{White mates\}$'
hasnt "mating move in force mode: no result" "$(xb - new force "$M" "usermove g1g7" "ping 1")" '^1-0'

section "EXT-62 pondering"
py <<'P'
from uciclient import *
THINK = re.compile(r"^ *(\d+)[.+ ]? *-?\d+ +\d+ +\d+ +\S")

def start(mode):
    e = Engine(args=("--option", "RandomSeed=1"), std=False)
    for x in ("xboard", "protover 2"): e.send(x)
    e.wait("^feature done=1", 5)
    for x in ("new", mode, "post", "st 1", "usermove e2e4"): e.send(x)
    t, l, _ = e.wait("^move ", 10)
    return e, l

def hint(e):
    e.send("hint"); l = e.wait("^Hint: ", 5)[1]
    return l[6:] if l else None

def answer(e, move):
    t0 = e.send("usermove " + move); t, l, ls = e.wait("^(move |Illegal)", 10)
    d = [int(m[1]) for m in map(THINK.match, ls) if m]
    return l, d, (t - t0) if t else None

e, l = start("hard"); check("hard: answer to e2e4", l, l)
time.sleep(0.7); h = hint(e); check("hint names the expected move", h, h)
e.send("?"); _, m, _ = e.wait("^move ", 1.0); check("? while pondering: no move", m is None, m)
if h:
    l, d, _ = answer(e, h)
    check("expected move: search goes on, no thinking line of depth 1", l and l.startswith("move ") and 1 not in d, f"depths {d[:4]}, {l}")
e.quit()

e, l = start("hard"); time.sleep(0.7); h = hint(e)
other = "a2a3" if h not in ("a3", "a2a3") else "h2h3"
l, d, _ = answer(e, other)
# pondering goes on until SiCE has read the move, so lines of the old search may come first: their depths go on rising
old, new = (d[:d.index(1)], d[d.index(1):]) if 1 in d else (d, [])
check("other move: new search from depth 1", l and l.startswith("move ") and new and old == sorted(old) and new == sorted(new), f"{other}, depths {d[:6]}, {l}")
e.quit()

e, l = start("easy"); time.sleep(0.7); h = hint(e)
n = [x for x in iter(lambda: e.wait(".", 0.3)[1], None) if THINK.match(x)]
check("easy: no thinking after the own move", not n, n[:1])
l, d, _ = answer(e, h or "g1f3")
check("easy: new search from depth 1", l and l.startswith("move ") and d and d[0] == 1, f"depths {d[:4]}, {l}")
e.quit()
P
finish
