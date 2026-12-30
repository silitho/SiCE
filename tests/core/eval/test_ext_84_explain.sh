#!/bin/bash
# EXT-84 explain: the static evaluation in words (FR-174), compared with eval, with the mirrored position and with the board
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-84  examples of the SPEC"
out="$(sice explain 2>&1)"; eq "start position: exit code" "$?" 0
eq "start position" "$(printf '%s\n' "$out" | head -2)" "The position is about equal (+0.14 without a search).
No part of the evaluation stands out."
out="$(sice explain "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" 2>&1)"
has "a rook up: decisive" "$out" '^White has a decisive advantage \(\+[0-9]+\.[0-9]{2} without a search\)\.$'; has "a rook up: material" "$out" '^White is up a rook'
has "passed pawn on d6" "$(sice explain "4k3/8/3P4/8/8/8/8/4K3 w - - 0 1" 2>&1)" 'passed pawn on d6'
has "less safe king" "$(sice explain "r2qr1k1/pp1n1pp1/2p2n1p/3pN3/1b1P4/2NBP3/PPQ2PPP/R4RK1 w - - 0 13" 2>&1)" "^Black's king on g8 is less safe"
has "check" "$(sice explain "4k3/8/8/8/8/8/4r3/4K3 w - - 0 1" 2>&1)" '^White is in check\.$'
eq "mate: only the result" "$(sice explain "R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1" 2>&1 | sed 's/:.*//')" "Result"
eq "stalemate: only the result" "$(sice explain "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1" 2>&1 | sed 's/:.*//')" "Result"
out="$(sice explain "not a position" 2>&1)"; eq "invalid FEN: exit code" "$?" 1; eq "invalid FEN: message" "$out" "info string error: invalid FEN"

section "EXT-84  console and UCI"
F="r2qr1k1/pp1n1pp1/2p2n1p/3pN3/1b1P4/2NBP3/PPQ2PPP/R4RK1 w - - 0 13"; want="$(sice explain "$F" 2>&1)"
has "console, argument: usage" "$(con "explain x")" '^Usage: explain'
has "UCI, argument: usage" "$(uci "explain x")" '^info string error: Usage: explain'
eq "console: fen is the same before and after" "$(con "fen $F" fen explain fen | grep -cF "$F" )" "$(con "fen $F" fen fen | grep -cF "$F")"
eq "console: same text" "$(con "fen $F" explain | grep -A20 'without a search')" "$want"
eq "UCI: same text" "$(uci "position fen $F" explain | grep -A20 'without a search')" "$want"
eq "EvalBlur changes nothing" "$(uci "setoption name EvalBlur value 100" "position fen $F" explain | grep -A20 'without a search')" "$want"

section "EXT-84  short search (ME-428)"
HANG="r2qk2r/pb3pp1/1p1bp3/3pN2p/8/4P2P/PP2BPP1/R1BQ1RK1 b kq - 0 15"
out="$(sice explain "$HANG" 2>&1)"
has "a hanging knight: evaluation" "$out" '^White has a decisive advantage \('
has "a hanging knight: the search corrects it" "$(printf '%s\n' "$out" | sed -n 2p)" '^A short search sees it differently: (The position is about equal|Black is (slightly )?better) \([+-][0-9]+\.[0-9]{2}\)\.$'
has "in the middle of an exchange" "$(sice explain "4r1k1/pp1n1pp1/2p4p/3p4/3P4/2P1r1P1/PP3P1P/1B2R1K1 w - - 0 25" 2>&1)" '^A short search sees it differently: (The position is about equal|Black is slightly better) \('
has "mate" "$(sice explain "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1" 2>&1)" '^A short search finds a mate: White mates in 1\.$'
has "mate for Black" "$(sice explain "r5k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1" 2>&1)" '^A short search finds a mate: Black mates in 1\.$'
hasnt "start position: nothing to correct" "$(sice explain 2>&1)" 'short search'

section "EXT-84  facts from amateur games (ME-428)"
hasnt "a pinned pawn attacks nothing" "$(sice explain "r3k2r/pp1q1p2/2pBpp2/2P2N2/3P3p/5Q2/PP3PB1/RN2R1K1 w - - 8 30" 2>&1)" 'attacked by a pawn'
hasnt "a pawn that can advance freely is not backward" "$(sice explain "rnbq1rk1/ppp2pbp/6p1/4p3/3P1B2/2N2N2/PPP3PP/R2QKB1R w KQ - 0 10" 2>&1)" 'backward'
out="$(sice explain "8/4R2p/6p1/2k2pK1/7P/8/6P1/1r6 b - - 1 48" 2>&1)"
hasnt "no passed pawn, no sentence about passed pawns" "$out" 'passed pawn'; has "king attacks pawns" "$out" "^White's king attacks the black pawns \("

section "EXT-84  many positions"
py "$DATA/wac.epd" "$DATA/test_positions.epd" <<'P'
import sys
from uciclient import *
e = Engine()
TERMS = ("white", "stm", "scale", "values")
STEP = {"knight": [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)],
        "rook": [(1, 0), (-1, 0), (0, 1), (0, -1)], "bishop": [(1, 1), (1, -1), (-1, 1), (-1, -1)]}
STEP["queen"] = STEP["rook"] + STEP["bishop"]
def board(fen):
    b = {}
    for r, row in enumerate(fen.split()[0].split("/")):
        f = 0
        for c in row:
            if c.isdigit(): f += int(c)
            else: b[f, 7 - r] = c; f += 1
    return b
def sq(s): return "abcdefgh".index(s[0]), int(s[1]) - 1
def explain(fen):
    e.send("position fen " + fen); e.ready(); e.send("explain"); e.send("isready"); return e.wait("^readyok", 20)[2]
def value_of(l):
    m = None if l.startswith("A short search ") else re.search(r" \(([+-]\d+\.\d\d)\)\.$", l); return round(float(m[1]) * 100) if m else None
def verdict(cp):
    a = abs(cp); s = "White" if cp > 0 else "Black"
    if a < 25: return "The position is about equal"
    return s + (" is slightly better" if a < 70 else " is better" if a < 150 else " is clearly better" if a < 300 else " has a decisive advantage")
def grade(cp): return sum(abs(cp) >= x for x in (25, 70, 150, 300)) * (1 if cp > 0 else -1)
def swapped(l):
    """the same sentence for the mirrored position"""
    l = re.sub(r"\b(White|Black|white|black)\b", lambda m: {"White": "Black", "Black": "White", "white": "black", "black": "white"}[m[1]], l)
    l = re.sub(r"\b([a-h])([1-8])\b", lambda m: m[1] + str(9 - int(m[2])), l)
    l = re.sub(r"\b([1-8])(st|nd|rd|th) rank", lambda m: "%d%s rank" % (9 - int(m[1]), {1: "st", 2: "nd", 3: "rd"}.get(9 - int(m[1]), "th")), l)
    return re.sub(r"\(([+-])(\d+\.\d\d)", lambda m: "(" + ("-" if m[1] == "+" and m[2] != "0.00" else "+") + m[2], l)
def norm(l): return sorted(re.findall(r"[\w+.'-]+", l))      # the order of squares in a list may differ
def worst(l, b):
    """an own count of the safe squares"""
    m = re.match(r"^(White|Black)'s worst piece is the (\w+) on (\w\d), with (\d+) safe squares?\.$", l)
    if not m: return False
    white, p, s = m[1] == "White", m[2], sq(m[3]); letter = {"knight": "n", "bishop": "b", "rook": "r", "queen": "q"}[p]
    if b.get(s) != (letter.upper() if white else letter): return False
    n = 0
    for dx, dy in STEP[p]:
        x, y = s[0] + dx, s[1] + dy
        while 0 <= x < 8 and 0 <= y < 8:
            own = (x, y) in b and b[x, y].isupper() == white
            d = 1 if white else -1; pawn = "p" if white else "P"
            if not own and b.get((x - 1, y + d)) != pawn and b.get((x + 1, y + d)) != pawn: n += 1
            if (x, y) in b or p == "knight": break
            x += dx; y += dy
    return n == int(m[4])
def passed(s, b):
    c = b.get(s)
    if c not in ("P", "p"): return False
    d, foe = (1, "p") if c == "P" else (-1, "P")
    return not any(b.get((x, y)) == foe for x in (s[0] - 1, s[0], s[0] + 1) for y in range(8) if (y - s[1]) * d > 0)
def isolated(s, b): return b.get(s) in ("P", "p") and not any(b.get((x, y)) == b[s] for x in (s[0] - 1, s[0] + 1) for y in range(8))

fens = [" ".join(l.split()[:4]) + " 0 1" for p in sys.argv[1:] for l in open(p) if re.match(r"^\S+/\S+ [wb] ", l)]
fens += ["k7/8/8/3b4/8/8/8/K2BB3 w - - 0 1", "4k3/8/8/8/8/8/4r3/4K3 w - - 0 1"]
bad = {k: [] for k in ("verdict", "search", "terms", "order", "mirror", "worst", "king", "passed", "isolated", "shape")}; seen = dict.fromkeys(bad, 0)
for fen in fens:
    ls = explain(fen); t = evaluate(e, fen); b = board(fen)
    if ls and ls[0].startswith("Result:"): continue
    def note(k, good, d=""):
        seen[k] += 1
        if not good: bad[k].append((fen, d))
    m = re.match(r"^(.*) \(([+-]\d+\.\d\d) without a search\)\.$", ls[0])
    note("verdict", m and round(float(m[2]) * 100) == t["white"] and m[1] == verdict(t["white"]), (ls[0], t["white"]))
    want = sorted((v[2] for k, v in t.items() if k not in TERMS and abs(v[2]) >= 15), key=lambda v: -abs(v))
    got = [value_of(l) for l in ls[1:] if value_of(l) is not None]
    note("terms", sorted(want) == sorted(got) and (bool(want) != ("No part of the evaluation stands out." in ls)), (got, want))
    note("order", [abs(v) for v in got] == [abs(v) for v in want], (got, want))
    # everything else is the draw scaling, the check and the worst pieces, in this order around the terms
    kind = ["s" if l.startswith("A short search ") else "d" if l.startswith("The ending is drawish: ") else "c" if l.endswith(" is in check.") else "w" if "worst piece is" in l else "t" for l in ls[1:]]
    note("shape", re.match("^s?d?c?t+w{0,2}$", "".join(kind)), kind)
    s = [l for l in ls if l.startswith("A short search sees it differently: ")]
    if s:
        # the named verdict fits its value (tablebase results have none) and is two grades or more away
        m = re.match(r"^A short search sees it differently: (.*?)(?: \(([+-]\d+\.\d\d)\))?\.$", s[0])
        cp = round(float(m[2]) * 100) if m[2] else 10000 if m[1].startswith("White") else -10000
        note("search", m[1] == verdict(cp) and abs(grade(cp) - grade(t["white"])) >= 2, (s[0], t["white"]))
    for l in ls:
        if "worst piece" in l: note("worst", worst(l, b), l)
        for side, s in re.findall(r"(White|Black)'s king on (\w\d)", l): note("king", b.get(sq(s)) == ("K" if side == "White" else "k"), l)
        for side, part in re.findall(r"(White|Black)(?:'s| has)(?: \w+)? passed pawns? on ([a-h][1-8](?:(?:, | and )[a-h][1-8])*)", l):
            for s in re.findall(r"[a-h][1-8]", part): note("passed", passed(sq(s), b) and b[sq(s)] == ("P" if side == "White" else "p"), l)
        for part in re.findall(r"isolated pawns? on ([a-h][1-8](?:(?:, | and )[a-h][1-8])*)", l):
            for s in re.findall(r"[a-h][1-8]", part): note("isolated", isolated(sq(s), b), l)
    # the search is not symmetric, its line may differ
    ls = [l for l in ls if not l.startswith("A short search ")]
    x = [l for l in explain(mirror(fen)) if not l.startswith("A short search ")]; a = sorted(norm(swapped(l)) for l in ls)
    note("mirror", a == sorted(norm(l) for l in x), next(((l, x) for l in ls if norm(swapped(l)) not in [norm(y) for y in x]), ""))
names = {"verdict": "total and verdict as in eval", "search": "short search: verdict fits its value and is at least two grades away", "terms": "one sentence for each term of at least 15 cp, with its value", "order": "largest value first",
         "shape": "order of the parts", "mirror": "mirrored position: same statements with swapped sides", "worst": "worst piece: right square and number of safe squares",
         "king": "king squares", "passed": "passed pawns are passed", "isolated": "isolated pawns are isolated"}
for k, n in names.items(): check(f"{n} ({seen[k]} checked)", seen[k] >= 10 and not bad[k], f"{len(bad[k])} wrong, e.g. {bad[k][:2]}" if bad[k] else "")
e.quit()
P
finish
