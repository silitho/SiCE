#!/bin/bash
# EXT-85 hint 1, 2, 3 in the console: theme, piece and move of the same suggestion (FR-175)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
M1="6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1"
o() { local a=(); while [ "$1" != -- ]; do a+=(--option "$1"); shift; done; shift; printf '%s\n' "$@" | sice "${a[@]}" 2>&1; }
hints() { printf '%s\n' "$1" | grep -E '^(Theme|Piece|Hint|Result|Usage): '; }

section "EXT-85  examples of the SPEC"
eq "mate in 1" "$(hints "$(con "fen $M1" "hint 1" "hint 2" "hint 3")")" "Theme: mate in 1
Piece: rook on a1
Hint: Ra8# (a1a8), score #1"
eq "the order of the stages does not matter" "$(hints "$(con "fen $M1" "hint 3" "hint 1" "hint 2")" | sort)" "Hint: Ra8# (a1a8), score #1
Piece: rook on a1
Theme: mate in 1"
eq "promotion" "$(hints "$(con "level depth 6" "fen 8/P6k/8/8/8/8/8/K7 w - - 0 1" "hint 1")")" "Theme: promote a pawn"
eq "only one legal move" "$(hints "$(con "level depth 6" "fen 7k/6q1/8/8/8/8/8/7K w - - 99 80" "hint 1")")" "Theme: there is only one legal move"
eq "book move" "$(hints "$(o "MainBookFile=$DATA/book_e4.bin" OwnBook=true -- new "hint 1" "hint 2" "hint 3")")" "Theme: fight for the centre
Piece: pawn on e2
Hint: e4 (e2e4, book)"
has "stalemate: result" "$(hints "$(con "fen 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1" "hint 1")")" '^Result: 1/2-1/2'
for a in 4 x "1 2" 0; do has "hint $a: usage" "$(con "fen $M1" "hint $a")" '^Usage: hint'; done
eq "fen is the same before and after" "$(con "fen $M1" fen "hint 1" "hint 2" "hint 3" fen | grep -cF "$M1")" "$(con "fen $M1" fen fen | grep -cF "$M1")"

section "EXT-85  themes"
theme() { local w="$1" f="$2"; shift 2; eq "$w" "$(hints "$(con "level depth 8" "fen $f" "$@" "hint 1")")" "Theme: $w"; }
theme "delay the mate" "8/8/8/8/8/5k2/q7/6K1 w - - 0 1"
theme "answer the check" "rnbqk1nr/pppp1ppp/8/4p3/1b1PP3/8/PPP2PPP/RNBQKBNR w KQkq - 1 3"
theme "recapture" "r1bqkbnr/1ppp1ppp/p1n5/1B2p3/4P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 0 4" force b5c6
theme "win material" "4k3/8/8/3q4/8/8/8/3RK3 w - - 0 1"
theme "improve your position" "4k3/pppppppp/8/8/8/8/PPPPPPPP/4KR2 w - - 0 1"
# a check that stops a mate threat: the threat comes first (since 0.3.72)
eq "stop a mate threat with a check" "$(hints "$(con "level depth 14" "fen 6k1/5p1p/8/2Q5/8/5bPq/r4P1P/6K1 w - - 0 1" "hint 1")")" "Theme: stop a mate threat"

section "EXT-85  the stages belong together"
py "$DATA/wac.epd" <<'P'
import sys
from uciclient import *
THEMES = r"""there is only one legal move|mate in \d+|delay the mate|answer the check|promote a pawn|bring the king into safety|recapture|win material|stop a mate threat
|threaten mate|a sacrifice|a discovered attack|a double attack|pin a piece|win material by force|an exchange|a capture|give check|meet a threat to your material
|advance a passed pawn|a pawn break|fight for the centre|develop a piece|use an open file|activate the king|improve your position""".replace("\n", "")
NAME = dict(zip("pnbrqk", ("pawn", "knight", "bishop", "rook", "queen", "king")))
c = Engine(std=False); u = Engine()
def hint(n):
    c.send(f"hint {n}"); return c.wait("^(Theme|Piece|Hint|Result): ", 60)[1] or ""
def move_of(l):
    m = re.match(r"^Hint: \S+ \((\w+)(?:, book)?\)", l); return m[1] if m else ""
def piece_on(fen, s):
    row = fen.split("/")[8 - int(s[1])].split()[0]; f = 0
    for ch in row:
        if ch.isdigit(): f += int(ch)
        else:
            if "abcdefgh"[f] == s[0]: return ch
            f += 1
    return ""
def legal(fen):
    u.log.clear(); u.send("position fen " + fen); u.send("divide 1"); u.ready()
    return [m[1] for m in (re.match(r"^(\w{4,5}): 1$", x) for x in u.log) if m]
c.send("level depth 6"); fens = wrong = 0
fens = [" ".join(l.split()[:4]) + " 0 20" for l in open(sys.argv[1])]
bad = {k: [] for k in ("format", "piece", "repeat", "mate", "special", "first")}; themes = {}
for i, fen in enumerate(fens):
    c.send("fen " + fen); order = [(1, 2, 3), (3, 2, 1), (2, 3, 1)][i % 3]
    r = {n: hint(n) for n in order}; again = {n: hint(n) for n in (1, 2, 3)}
    m = move_of(r[3]); t = r[1][7:]; themes[re.sub(r"\d+", "n", t)] = themes.get(re.sub(r"\d+", "n", t), 0) + 1
    if not re.match("^Theme: (" + THEMES + ")$", r[1]) or re.search(r"\b[a-h][1-8]\b", r[1].replace("d4, e4", "")): bad["format"].append((fen, r[1]))
    if not m or r[2] != f"Piece: {NAME.get(piece_on(fen, m[:2]).lower())} on {m[:2]}": bad["piece"].append((fen, r[2], r[3]))
    if r != again: bad["repeat"].append((fen, r, again))
    s = re.search(r"score (#-?\d+)", r[3]); s = s[1] if s else ""
    lm = legal(fen)
    # the themes with an objective criterion; they come first in the list of the SPEC
    want = "there is only one legal move" if len(lm) == 1 else "mate in " + s[1:] if s and s[1] != "-" else "delay the mate" if s else None
    if want and t != want or not want and re.match("there is only|mate in|delay", t): bad["mate"].append((fen, t, r[3]))
    kind = NAME.get(piece_on(fen, m[:2]).lower()); early = r"there is only|mate in|delay|answer the check"
    if len(m) == 5 and not re.match(early + "|promote", t) or t == "promote a pawn" and len(m) != 5: bad["special"].append((fen, t, r[3]))
    taken = piece_on(fen, m[2:4]) if m else ""
    if t in ("an exchange", "a capture", "win material", "recapture") and not taken: bad["special"].append((fen, t, r[3]))
    if t in ("a pawn break", "advance a passed pawn", "fight for the centre") and kind != "pawn" or t == "develop a piece" and kind not in ("knight", "bishop") or t == "activate the king" and kind != "king":
        bad["special"].append((fen, t, r[3]))
print("NOTE " + ", ".join(f"{k} {n}" for k, n in sorted(themes.items(), key=lambda x: -x[1])))
for k, text in (("format", "a theme of the SPEC, no square"), ("piece", "hint 2 names the piece and start square of the move of hint 3"), ("repeat", "repeated: same lines"),
                ("mate", "only move, mate in n and delay the mate exactly when they apply"), ("special", "theme fits the kind of the move")):
    check(f"{len(fens)} positions: {text}", not bad[k], bad[k][:2] or "")
c.send("new"); c.send("force")
bad = []
for mv in ("e4", "d5", "exd5", "e6", "dxe6", "fxe6"):
    c.send(mv); c.wait("^Side to move", 5); p = hint(2); h = hint(3); hint(1)
    if not move_of(h) or not p.endswith(" on " + move_of(h)[:2]): bad.append((mv, p, h))
check("after each move of e4 d5 exd5 e6 dxe6 fxe6: hint 2 fits hint 3", not bad, bad or "")
c.send("fen r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 0 4"); c.send("hint"); a = c.wait("^Hint: ", 60)[1]
check("the stages after a hint without number: same move", hint(3) == a and hint(2).endswith(" on " + move_of(a)[:2]), a)
c.send("fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1"); c.send("analyze"); c.wait(r"^ *\d+ +\S+ +[\d.]+s", 20); c.send("hint 1")
_, l, _ = c.wait("^Analysis stopped", 10); check("analyze: hint 1 ends the analysis", l); check("analyze: then the theme", (c.wait("^Theme: ", 20)[1] or "") == "Theme: mate in 1")
c.quit(); u.quit()
P

# ME-428: a piece that is won back at once is no sacrifice
has "not a sacrifice: Nxd5 opens the bishop" "$(con "level depth 12" "fen r2qk2r/ppp1bppp/3p1n2/3Pp1B1/3nP3/2N2B2/PPP2PPP/R2Q1RK1 b kq - 4 9" "hint 1" "hint 3")" '^Theme: a discovered attack$'
finish
