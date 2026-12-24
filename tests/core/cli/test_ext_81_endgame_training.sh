#!/bin/bash
# EXT-81 console: endgame training with "new endgame <material>" (FR-163)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
NOQUEEN="rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
BEFORE="4k3/8/8/8/8/8/4P3/4K3 w - - 3 9"
o() { local a=(); while [ "$1" != -- ]; do a+=(--option "$1"); shift; done; shift; printf '%s\n' "$@" | sice "${a[@]}" 2>&1; }
fen_of() { printf '%s\n' "$1" | grep -E '^[1-8a-zA-Z]+/[1-8a-zA-Z/]+ [wb] ' | tail -1; }
hello() { echo "^Endgame $1: you play White, SiCE defends\\. $2\$"; }
WINS="White wins with best play\\."; UNKNOWN="Result unknown: no table for this material\\."

section "EXT-81  message and position"
for m in KRK KQK KBNK KPK KQKR KBBK; do
    has "$m: White wins" "$(o "SyzygyPath=<empty>" -- "new endgame $m")" "$(hello $m "$WINS")"
done
has "KRPKR without a table: result unknown" "$(o "SyzygyPath=<empty>" -- "new endgame KRPKR")" "$(hello KRPKR "$UNKNOWN")"
has "Bitbases false and no Syzygy: result unknown" "$(o "SyzygyPath=<empty>" "Bitbases=false" -- "new endgame KRK")" "$(hello KRK "$UNKNOWN")"
out="$(con "new endgame krk")"; has "krk: same as KRK" "$out" "$(hello KRK "$WINS")"
has "board after the message" "$(printf '%s\n' "$out" | sed -n '/^Endgame/{n;p;}')" '^8 '
a="$(fen_of "$(o RandomSeed=5 -- "new endgame KBNK" fen)")"; b="$(fen_of "$(o RandomSeed=5 -- "new endgame KBNK" fen)")"
eq "RandomSeed 5: twice the same position" "$b" "$a"
n="$(for i in 1 2 3 4; do fen_of "$(con "new endgame KBNK" fen)"; done | sort -u | wc -l | tr -d ' ')"
ok "without RandomSeed: different positions ($n of 4)" test "$n" -ge 2

section "EXT-81  refused: the game stays as it was"
keep() { eq "$1: position unchanged" "$(fen_of "$2")" "$BEFORE"; }
for m in KNNK KBK; do
    out="$(o "SyzygyPath=<empty>" -- "fen $BEFORE" "new endgame $m" fen)"
    has "$m: no position found" "$out" "^No position found that White wins with $m\$"; keep "$m" "$out"
done
for m in KK KKR KRXK KRPPKRPP RKK K; do
    out="$(con "fen $BEFORE" "new endgame $m" fen)"; has "$m: unknown" "$out" "^Unknown endgame: $m "; keep "$m" "$out"
done
out="$(con "fen $BEFORE" "new endgame" fen)"; has "without material: usage" "$out" '^Usage: '; keep "without material" "$out"
hasnt "7 pieces are allowed" "$(o "SyzygyPath=<empty>" -- "new endgame KRPPKRP")" 'Unknown endgame'

section "EXT-81  resigning"
G=("new endgame KRK" "level depth 6"); NQ=("level depth 6" "fen $NOQUEEN" e2e4 d2d4 g1f3)
has "a new position with fen ends the training: SiCE resigns again" "$(o "Can resign=true" "Resign threshold=100" -- "${G[@]}" "${NQ[@]}")" '^SiCE resigns'

section "EXT-81  positions and a whole game"
py "$SYZYGY" <<'P'
import sys
from uciclient import *
STEP = {"N": [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)],
        "R": [(1, 0), (-1, 0), (0, 1), (0, -1)], "B": [(1, 1), (1, -1), (-1, 1), (-1, -1)]}
STEP["Q"] = STEP["K"] = STEP["R"] + STEP["B"]
def squares(fen):
    b = {}
    for r, row in enumerate(fen.split()[0].split("/")):
        f = 0
        for c in row:
            if c.isdigit(): f += int(c)
            else: b[f, 7 - r] = c; f += 1
    return b
def attacked(b, t, white):
    for (f, r), p in b.items():
        if p.isupper() != white: continue
        k = p.upper()
        if k == "P":
            if t[1] - r == (1 if white else -1) and abs(t[0] - f) == 1: return True
            continue
        for df, dr in STEP[k]:
            x, y = f + df, r + dr
            while 0 <= x < 8 and 0 <= y < 8:
                if (x, y) == t: return True
                if (x, y) in b or k in "NK": break
                x += df; y += dr
    return False
def name(sq): return "abcdefgh"[sq[0]] + str(sq[1] + 1)

u = Engine({"Hash": 64})            # a second engine gives the legal moves and mates
def bad(fen, white, black):
    """what is wrong with this position, or an empty string"""
    b = squares(fen); f = fen.split()
    if sorted(c for c in b.values() if c.isupper()) != sorted(white) or sorted(c for c in b.values() if c.islower()) != sorted(black.lower()): return "material"
    if f[1] != "w" or f[2:5] != ["-", "-", "0"]: return "side to move, castling, en passant or clock"
    king = {c: s for s, c in b.items() if c in "Kk"}
    if attacked(b, king["K"], False) or attacked(b, king["k"], True): return "check"
    for side in "Bb":
        s = [sum(q) % 2 for q, c in b.items() if c == side]
        if len(s) == 2 and s[0] == s[1]: return "bishops on the same colour"
    u.send("position fen " + fen); u.send("divide 1"); u.ready()
    ms = [m[1] for m in (re.match(r"^([a-h][1-8][a-h][1-8][qrbn]?): 1$", x) for x in u.log[-300:]) if m]
    u.log.clear()
    if not ms: return "no legal move"
    if any(len(m) == 5 for m in ms): return "promotion"
    if any(m[2:4] in map(name, b) for m in ms): return "capture"
    if any(" score mate 1 " in x for x in infos(u.go("fen " + fen, "depth 2")[2])): return "mate in 1"
    return ""
c = Engine(std=False, args=("--option", "SyzygyPath=<empty>"))
def new(material):
    c.send("new endgame " + material); c.wait("^Endgame", 60); c.send("fen")
    return c.wait(r"^[1-8a-zA-Z]+/[1-8a-zA-Z/]+ [wb] ", 10)[1]
for w, k, n in (("KR", "K", 30), ("KQ", "K", 30), ("KP", "K", 30), ("KBB", "K", 15), ("KBN", "K", 10), ("KQ", "KR", 15), ("KRP", "KR", 30), ("KBBP", "KBB", 15)):
    fens = [new(w + k) for _ in range(n)]
    wrong = [(f, bad(f, w, k)) for f in fens if not f or bad(f, w, k)]
    check(f"{w}{k}: {n} positions: material, no check, no capture, promotion or mate, bishops", not wrong, wrong[:2] or "")
if len(sys.argv) > 1 and sys.argv[1]:
    s = Engine({"SyzygyPath": sys.argv[1], "Bitbases": "false"})
    for m in ("KPK", "KQKR", "KBNK"):
        lines = [(f, infos(s.go("fen " + f, "depth 4")[2])[-1]) for f in (new(m) for _ in range(15))]
        lost = [x for x in lines if not re.search(r"score (cp [1-9]\d{2,}|mate [1-9])", x[1]) or int(value(x[1], "tbhits") or 0) == 0]
        check(f"{m}: Syzygy confirms the win in 15 positions", not lost, lost[:2] or "")
    s.quit()
    d = Engine(std=False, args=("--option", "SyzygyPath=" + sys.argv[1]))
    d.send("new endgame KNNKP"); _, l, _ = d.wait("^(Endgame|No position|Unknown)", 60)
    if os.path.exists(os.path.join(sys.argv[1], "KNNvKP.rtbw")): check("with SyzygyPath: 5 pieces, White wins", l and "White wins with best play." in l, l)
    else: skip("EXT-81: Syzygy with 5 pieces (no KNNvKP table)")
    d.quit()
else:
    skip("EXT-81: comparison with Syzygy (no tables)")
c.quit()

# White is played by the second engine. It gets all moves of the game, otherwise it could repeat positions. SiCE must play on to the mate although it may resign.
g = Engine(std=False, args=("--option", "Can resign=true", "--option", "Resign threshold=100", "--option", "SyzygyPath=<empty>"))
for m in ("KRK", "KQK"):
    g.log.clear(); g.send("level depth 6"); g.send("new endgame " + m); g.wait("^Endgame", 60); g.send("fen")
    fen = g.wait(r"^[1-8a-zA-Z]+/[1-8a-zA-Z/]+ [wb] ", 10)[1]; start = fen; moves = []; n = 0; res = None
    u.send("ucinewgame")
    while fen and n < 60 and not res:
        mv = u.go("fen " + start + (" moves " + " ".join(moves) if moves else ""), "movetime 150")[1]; n += 1
        g.send(mv); g.send("fen"); _, fen, seen = g.wait(r"^[1-8a-zA-Z]+/[1-8a-zA-Z/]+ [wb] ", 30)
        reply = next((m[1] for m in (re.match(r"^SiCE plays: .*\(([a-h][1-8][a-h][1-8])\)", x) for x in seen) if m), None)
        moves += [mv] + ([reply] if reply else [])
        res = next((x for x in seen if "Result:" in x or "resigns" in x), None)
    check(f"{m} with Can resign: game goes on to the mate", res and "1-0" in res and "resigns" not in res, f"{n} moves, {res}")
g.quit(); u.quit()
P

section "EXT-25  new during analyze"
py <<'P'
from uciclient import *
e = Engine(std=False)
for cmd, answer in (("new endgame KRK", "^Endgame KRK"), ("new odds queen", "^Fen: rnb1kbnr/|^8 r n b \\.")):
    e.send("new"); e.send("analyze"); e.wait(r"^ *6 +[+-]", 20); e.send(cmd)
    _, l, _ = e.wait("^Analysis stopped", 10); check(f"{cmd}: analysis stopped", l)
    _, l, _ = e.wait(answer, 30); check(f"{cmd}: carried out", l)
    e.send("hint"); _, l, seen = e.wait("^Hint", 30); check(f"{cmd}: the analysis does not go on", l and not any(re.match(r"^ *\d+ +[+-]?[#\d.-]+ +[\d.]+s ", x) for x in seen))
e.quit()
P
finish
