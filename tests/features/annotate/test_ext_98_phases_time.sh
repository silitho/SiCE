#!/bin/bash
# EXT-98 annotate: phases of the game and thinking times (ME-355)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-98"
py "$TMP" "$DATA/sice_selfplay.pgn" <<'P'
import random, subprocess, sys
from uciclient import *
T = sys.argv[1]; rnd = random.Random(98)
START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

# --- the games: name, player, start position, TimeControl, moves, clocks (text or None) after each move
def split(text): return [m for m in re.sub(r"\d+\.(\.\.)?", " ", text).split() if m not in ("*", "1-0", "0-1", "1/2-1/2")]
raw = open(sys.argv[2]).read().split("\n\n")
self_play = [split(x) for x in raw[1::2]][:12]
def clock(s, hours=True):                                    # tenths of a second as h:mm:ss, with a fraction if there is one
    s, t = divmod(s, 10); text = f"{s // 3600}:{s // 60 % 60:02d}:{s % 60:02d}"
    return text + (f".{t}" if t else "")
def clocks(n, inc, gaps=0.0):
    left = [6000, 6000]; out = []
    for k in range(n):
        left[k % 2] += inc * 10 - rnd.choice((3, 10, 25, 47, 120, 333)); left[k % 2] = max(left[k % 2], 1)
        out.append(None if rnd.random() < gaps else clock(left[k % 2]))
    return out
RUY = "e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6".split()
SHUFFLE = "Nf3 Nf6 Ng1 Ng8 Nh3 Nh6 Ng1 Ng8 a3 a6 h3 h6 Ra2 Ra7 Ra1 Ra8 Rh2 Rh7 Rh1 Rh8".split()
games = []
def add(name, moves, clk=None, tc=None, fen=START, player="?"):
    games.append(dict(name=name, player=player, fen=fen, tc=tc, moves=moves, clk=clk or [None] * len(moves)))
CONTROLS = ((None, 0), ("300+3", 3), ("40/5400+30:1800+10", 30), ("40/7200:3600", 0), ("-", 0), ("600", 0), ("60+1", 1), ("?", 0))
for i, m in enumerate(self_play):
    tc, inc = CONTROLS[i % len(CONTROLS)]
    add(f"self-play {i + 1}", m, clocks(len(m), inc, (0, 0.2)[i % 2]) if i < 10 else None, tc, player="Self")
add("example of the SPEC", RUY, ["0:03:00", None, "0:02:58", None, "0:03:00", None, "0:02:30", None], "180+2")
add("no clocks", RUY, None, "180+2")
add("king and pawn", ["Kd4", "Kd6"], fen="8/8/4k3/8/8/4K3/4P3/8 w - - 0 1")
add("time control: more time than before", RUY, ["0:01:00", "0:01:00", "0:50:00", "0:00:50", "0:49:00", "0:50:00", "0:48:00", "0:49:59.5"], "40/60:3000")
add("only the first moves have a clock", RUY[:4], ["0:05:00", "0:05:00", None, None], "300")
add("equal times: the first one counts", RUY, ["1:00:00", "1:00:00", "0:59:50", "0:59:55", "0:59:40", "0:59:50", "0:59:30", "0:59:45"], "3600")
add("Black moves first", ["Kd6", "Kd4", "Kd7"], ["0:01:00", "0:01:00", "0:00:55"], "60", fen="8/8/4k3/8/8/4K3/4P3/8 b - - 0 40")
for _ in range(10): add("shuffle", SHUFFLE, player="Opening only")
for _ in range(9): add("nine games", SHUFFLE, player="Nine")
with open(T + "/g.pgn", "w") as f:
    for g in games:
        g["side"] = len(g["name"]) % 2                       # colour of the player, the other name is "?"
        f.write('[Event "%s"]\n[White "%s"]\n[Black "%s"]\n' % (g["name"], *((g["player"], "?") if g["side"] == 0 else ("?", g["player"]))))
        f.write('[Result "*"]\n')
        if g["tc"]: f.write(f'[TimeControl "{g["tc"]}"]\n')
        if g["fen"] != START: f.write(f'[SetUp "1"]\n[FEN "{g["fen"]}"]\n')
        first, no = (1 if " b " in g["fen"] else 0), int(g["fen"].split()[5])
        text = []
        for k, (m, c) in enumerate(zip(g["moves"], g["clk"])):
            p = k + first; text.append(f"{no + p // 2}{'...' if p % 2 else '.'} {m}" + (rnd.choice((" {[%%clk %s]}", " {[%%eval 0.17] [%%clk %s]}")) % c if c else ""))
        f.write("\n" + " ".join(text) + " *\n\n")

# --- own calculation of the phases from the position before every move (positions: command fen of the console)
def positions(g):
    r = subprocess.run([os.environ["SICE_ENGINE"], "--no-ini"], input="\n".join(["fen " + g["fen"], "force", "fen"] + [x for m in g["moves"] for x in (m, "fen")]) + "\n",
                       capture_output=True, text=True, timeout=120)
    return re.findall(r"^([1-8a-zA-Z]+(?:/[1-8a-zA-Z]+){7}) [wb] ", r.stdout, re.M)[:-1]
def phase(board):
    pieces = sum(c in "QRBNqrbn" for c in board); rows = board.split("/")
    if pieces <= 6: return 2
    if pieces <= 10 or sum(c.isupper() for c in rows[7]) < 4 or sum(c.islower() for c in rows[0]) < 4: return 1
    return 0
NAMES = ("opening", "middlegame", "endgame")
def cp(comment):
    if "#" in comment: return -1000 if "-" in comment else 1000
    return max(-1000, min(1000, round(float(comment.split("/")[0]) * 100)))
def half_up(a, b): return (2 * a + b) // (2 * b)
def seconds(c): h, m, s = c.split(":"); return int(h) * 3600 + int(m) * 60 + float(s)

def run(margin, ms):
    r = subprocess.run([os.environ["SICE_ENGINE"], "--no-ini", "annotate", T + "/g.pgn", T + "/o.pgn", "time", str(ms), "margin", str(margin)], capture_output=True, text=True, timeout=900)
    log = [l.rstrip() for l in (r.stdout + r.stderr).splitlines()]
    out = [x for x in re.split(r"(?=^\[Event )", open(T + "/o.pgn").read(), flags=re.M) if x.strip()]
    check(f"margin {margin}: exit code, {len(games)} games written", r.returncode == 0 and len(out) == len(games), (r.returncode, len(out)))
    return log, out

def near(got, want):                                         # one decimal; a mean exactly in the middle may go either way
    return (got == "-") == (want is None) and (want is None or abs(float(got) - want) < 0.0501 and re.fullmatch(r"\d+\.\d", got))

for margin in (1, 60):
    log, out = run(margin, 5); wrong = {k: [] for k in ("phases", "time", "order", "sum", "log")}; seen = [set(), 0, 0]; players = {}
    for n, (g, text) in enumerate(zip(games, out), 1):
        if "pos" not in g: g["pos"] = positions(g)
        if len(g["pos"]) != len(g["moves"]): wrong["phases"].append((g["name"], "positions", len(g["pos"]), len(g["moves"]))); continue
        body = " ".join(re.sub(r"^\[.*\]$", "", text, flags=re.M).split())
        cut = re.search(r" \{(?:Phase |Time: |White: )", body).start() if "{Phase" in body else 0
        moves = re.findall(r"([A-Za-z][\w=+#-]*) (?:\$(\d) )?\{([^}]*)\}(?: \(([^)]*)\))?", body[:cut])
        tail = re.findall(r"\{([^}]*)\}", body[cut:]); black = " b " in g["fen"]; no = int(g["fen"].split()[5])
        if len(moves) != len(g["moves"]): wrong["order"].append((g["name"], "moves", len(moves))); continue
        ph, now = [], 0
        for b in g["pos"]: now = max(now, phase(b)); ph.append(now)
        st = {}                                              # (phase, side): moves, loss, ?, ??
        for k, (m, nag, played, line) in enumerate(moves):
            side = (k + black) % 2; s = st.setdefault((ph[k], side), [0, 0, 0, 0]); s[0] += 1
            if line:
                d = cp(re.findall(r"\{([^}]*)\}", line)[-1]) - cp(played); s[1] += max(0, -d if side else d)
            s[2] += nag == "2"; s[3] += nag == "4"
        def side_text(p, side):
            s = st.get((p, side)); return f"avg loss {half_up(s[1], s[0])} cp, {s[2]} ?, {s[3]} ??" if s else "no moves"
        want = [f"Phase {NAMES[p]}: White: {side_text(p, 0)} | Black: {side_text(p, 1)}" for p in sorted(set(ph))]
        got = [t for t in tail if t.startswith("Phase ")]
        if margin > 1: want, got = ([re.sub(r"avg loss \d+", "avg loss", x) for x in y] for y in (want, got))   # losses below the margin are not in the PGN
        if got != want: wrong["phases"].append((g["name"], got, want))
        seen[0] |= set(ph); seen[1] += len(set(ph)) == 3
        # thinking times
        inc = 0; m = re.match(r"^(?:\d+/)?\d+\+(\d+)", (g["tc"] or "").split(":")[0]); inc = int(m[1]) if m else 0
        side_t = ([], [])
        for k in range(2, len(moves)):
            a, b = g["clk"][k - 2], g["clk"][k]
            if a and b and round(seconds(a) + inc - seconds(b), 3) >= 0:
                side_t[(k + black) % 2].append((round(seconds(a) + inc - seconds(b), 3), bool(moves[k][1]), k))
        got = [t for t in tail if t.startswith("Time: ")]
        if not any(side_t):
            if got: wrong["time"].append((g["name"], got))
        else:
            seen[2] += 1; m = re.fullmatch(r"Time: White: (.*) \| Black: (.*)", got[0]) if len(got) == 1 else None
            for side in (0, 1) if m else ():
                v = side_t[side]; x = re.fullmatch(r"good moves (\S+)(?: s)?, marked moves (\S+)(?: s)?, longest (\S+) s \((\S+) (\S+)\)", m[side + 1])
                if not v: good = m[side + 1] == "no times"
                elif not x: good = False
                else:
                    mean = [[a for a, f, _ in v if f == mark] for mark in (False, True)]; mean = [sum(y) / len(y) if y else None for y in mean]
                    top = max(a for a, *_ in v); k = next(k for a, _, k in v if a == top); p = k + black
                    good = near(x[1], mean[0]) and near(x[2], mean[1]) and near(x[3], top) and (x[4], x[5]) == (f"{no + p // 2}{'...' if p % 2 else '.'}", moves[k][0])
                if not good: wrong["time"].append((g["name"], side, m[side + 1], v[:4]))
            if not m: wrong["time"].append((g["name"], got))
        # order at the end, sum of the marks, messages
        kinds = [t.split(":")[0].split()[0] for t in tail]
        if kinds != ["Phase"] * len(set(ph)) + ["Time"] * bool(any(side_t)) + ["White"] or not body.endswith("} *"): wrong["order"].append((g["name"], kinds))
        marks = lambda ts: [sum(int(v) for t in ts for v in re.findall(rf"(\d+) {re.escape(q)}(?!\?)", t)) for q in ("?", "??")]
        if marks(tail[:len(set(ph))]) != marks(tail[-1:]): wrong["sum"].append((g["name"], tail))
        mine = [l.split(f"annotate: game {n} ", 1)[1] for l in log if l.startswith(f"info string annotate: game {n} ")]
        if mine[-len(tail):] != tail: wrong["log"].append((g["name"], mine))
        for (p, side), s in st.items():
            if side != g["side"]: continue
            x = players.setdefault(g["player"], {}).setdefault(p, [0, 0]); x[0] += s[0]; x[1] += s[1]
    title = f"margin {margin}, {len(games)} games: "
    check(title + "phases and their values as in the SPEC", not wrong["phases"], wrong["phases"][:2] or "")
    check(title + "all three phases occur, some games have all of them", seen[0] == {0, 1, 2} and seen[1] >= 5, seen)
    check(title + f"thinking times as in the SPEC, {seen[2]} games with times", not wrong["time"] and seen[2] >= 12, wrong["time"][:2] or "")
    check(title + "phases, time, summary, result in this order", not wrong["order"], wrong["order"][:2] or "")
    check(title + "? and ?? of the phases add up to the summary", not wrong["sum"], wrong["sum"][:1] or "")
    check(title + "the same texts as info string", not wrong["log"], wrong["log"][:1] or "")
    if margin == 1:                                          # with margin 1 the PGN has every loss, so the values per player can be counted
        got = [(i, l) for i, l in enumerate(log) if " annotate: phases " in l]; first = min((i for i, l in enumerate(log) if " annotate: player " in l), default=0)
        want = []
        for name in ("Opening only", "Self"):
            count = sum(g["player"] == name for g in games)
            t = [f"{NAMES[p]} " + (f"avg loss {half_up(players[name][p][1], players[name][p][0])} cp" if p in players[name] else "no moves") for p in (0, 1, 2)]
            want.append(f"info string annotate: phases {name} games {count} " + ", ".join(t))
        check("line per player with 10 games", [l for _, l in got] == want, ([l for _, l in got], want))
        check("they come before all player lines", got and first > max(i for i, _ in got), (first, got[-1:]))

# the examples of the SPEC; with margin 5000 no move is marked
_, out = run(5000, 5)
get = lambda name: out[[g["name"] for g in games].index(name)]
x = re.search(r"\{Time: (.*?)\}", get("example of the SPEC"))
check("example of the SPEC: 12.0 s, longest 32.0 s", x and x[1] == "White: good moves 12.0 s, marked moves -, longest 32.0 s (4. Ba4) | Black: no times", x and x[1])
check("no clocks: no Time", "Time:" not in get("no clocks") and "Time:" not in get("king and pawn"))
check("king and pawn: only the endgame", re.findall(r"\{Phase (\w+)", get("king and pawn")) == ["endgame"])

# no line per player with reduced strength
few = open(T + "/g.pgn").read().split("\n\n[Event ")
open(T + "/h.pgn", "w").write("\n\n".join("[Event " + x.strip() for x in few if x.startswith('"shuffle"')) + "\n")
for option, line in (("Hash value 16", True), ("UCI_LimitStrength value true", False), ("Skill Level value 19", False), ("Use MCTS value true", False)):
    o = subprocess.run([os.environ["SICE_ENGINE"], "--no-ini"], input=f"uci\nsetoption name {option}\nannotate {T}/h.pgn {T}/h.out time 2\nquit\n", capture_output=True, text=True, timeout=300).stdout
    check(f"{option}: {'line' if line else 'no line'} per player", " annotate: wrote " in o and (" annotate: phases Opening only games 10 " in o) == line, "" if " annotate: wrote " in o else o[-300:])
P
finish
