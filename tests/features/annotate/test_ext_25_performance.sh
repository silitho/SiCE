#!/bin/bash
# EXT-25 annotate: estimated performance per player (FR-170, ME-257)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-25  annotate: estimated performance"
py "$TMP" <<'P'
import math, re, subprocess, sys
from uciclient import *
TMP = sys.argv[1]
GOOD = "e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6 O-O Be7 Re1 b5 Bb3 d6 c3 O-O h3 Nb8 d4 Nbd7".split()
MID = "Nf3 Nf6 Ng1 Ng8 Nh3 Nh6 Ng1 Ng8 a3 a6 h3 h6 Ra2 Ra7 Ra1 Ra8 Rh2 Rh7 Rh1 Rh8".split()
BAD = "e4 e5 Qh5 Ke7 a3 a6 h3 b6 c3 c5 d3 h6 Nd2 a5 g3 Na6 Bg2 Bb7 Ne2 Rc8".split()       # Qxe5# is possible on every move
START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

games = []                                                                        # white, black, moves, extra tags, counts
def add(n, white, black, moves, tags="", counts=True):
    games.extend([(white, black, moves, tags, counts)] * n)
add(20, "alice", "?", GOOD)
add(20, "Mid 20", "", MID)
add(19, "Mid 19", "", MID)
add(12, "?", "Zoe", MID)
add(2, "?", "Zoe", BAD, f'[SetUp "1"]\n[FEN "{START}"]\n', False)                 # none of these games counts for Zoe
add(2, "?", "Zoe", BAD, f'[Variant "Chess960"]\n[SetUp "1"]\n[FEN "{START}"]\n', False)
add(2, "?", "Zoe", BAD[:19], "", False)
add(10, "", "Bad", BAD)
add(9, "", "Nine", BAD)
add(12, "?", "?Unknown", BAD)
add(9, "", "Short", BAD); add(1, "", "Short", BAD[:19], "", False)                # 19 plies do not count
add(9, "", "Cut", BAD); add(1, "", "Cut", BAD[:19] + ["Qa1"], "", False)          # 19 plies, then an illegal move
add(9, "", "Late", MID); add(1, "", "Late", MID + ["Qh5"])                        # 20 plies, then an illegal move
add(6, "Both", "", MID); add(6, "", "Both", GOOD)                                 # one player with both colours
add(9, "", "\u00c4rger", MID); add(1, "", "\u00c4rger", MID, '[Variant "Standard"]\n')

def write(path, games):
    with open(path, "w", encoding="utf-8") as f:
        for i, (w, b, moves, tags, _) in enumerate(games):
            text = " ".join((f"{k // 2 + 1}. " if k % 2 == 0 else "") + m for k, m in enumerate(moves))
            f.write(f'[Event "{i}"]\n[White "{w}"]\n[Black "{b}"]\n[Result "*"]\n{tags}\n{text} *\n\n')
write(TMP + "/p.pgn", games)

# margin 1 marks every move with a loss, so the evaluations in the PGN give the exact loss of every move
r = subprocess.run([os.environ["SICE_ENGINE"], "--no-ini", "annotate", TMP + "/p.pgn", TMP + "/p.out", "time", "5", "margin", "1"],
                   capture_output=True, text=True, encoding="utf-8", timeout=600)
log = (r.stdout + r.stderr).splitlines()
text = open(TMP + "/p.out", encoding="utf-8").read()
check("exit code", r.returncode == 0, r.returncode)

def cp(comment):
    """Evaluation from White's side, limited to 1000 cp, mate included."""
    if "#" in comment:
        return -1000 if "-" in comment else 1000
    return max(-1000, min(1000, round(float(comment.split("/")[0]) * 100)))

out = [g for g in re.split(r"(?=^\[Event )", text, flags=re.M) if g.strip()]
check("all games written", len(out) == len(games), f"{len(out)} of {len(games)}")
stat = {}                                                                         # player: [games, moves, loss]
for g, (white, black, sent, _, counts) in zip(out, games):
    body = " ".join(re.sub(r"^\[.*\]$", "", g, flags=re.M).split()).split("{White: ")[0]
    moves = re.findall(r"([A-Za-z][\w=+#-]*) (?:\$\d )?\{([^}]*)\}(?: \(([^)]*)\))?", body)
    if not counts:
        continue
    for side, name in enumerate((white, black)):
        if name and not name.startswith("?"):
            s = stat.setdefault(name, [0, 0, 0]); s[0] += 1
            for _, played, line in moves[side::2]:
                s[1] += 1
                if line:
                    loss = cp(re.findall(r"\{([^}]*)\}", line)[-1]) - cp(played)
                    s[2] += max(0, -loss if side else loss)

want = []
for name in sorted(stat, key=lambda x: x.encode()):
    n, moves, loss = stat[name]
    if n < 10:
        continue
    elo = 5030 - 840 * math.log(loss / moves + 1)
    e = 50 * math.floor(elo / 50 + 0.5)
    p = "below 800 Elo" if elo < 800 else "above 2400 Elo" if elo > 2400 else f"about {e} Elo (+-{270 if n < 20 else 230})"
    want.append(f"info string annotate: player {name} games {n} avg loss {(2 * loss + moves) // (2 * moves)} cp, performance {p}")
got = [l.rstrip() for l in log if " annotate: player " in l]
players = lambda ls: [re.sub(r".*player (.*) games.*", r"\1", l) for l in ls]
check("players with 10 counted games, sorted by bytes", players(got) == ["Bad", "Both", "Late", "Mid 19", "Mid 20", "Zoe", "alice", "\u00c4rger"], players(got))
for w in want:
    check(w.split("annotate: ")[1], w in got, "" if w in got else [l for l in got if players([l]) == players([w])])
check("below 800, in between with 270 and 230, and above 2400 all occur", all(any(x in l for l in got) for x in ("below 800", "(+-270)", "(+-230)", "above 2400")))
at = [i for i, l in enumerate(log) if " annotate: player " in l]
check("directly before the wrote line", at and at == list(range(at[0], at[0] + len(at))) and " annotate: wrote " in log[at[-1] + 1])
check("not in the PGN", "performance" not in text)

# no estimate with reduced strength or MCTS
write(TMP + "/q.pgn", [("", "Bad", BAD, "", True)] * 10)
for options, line in (((), True), (("UCI_LimitStrength true",), False), (("Skill Level 19",), False), (("NpsLimit 500000",), False), (("Use MCTS true",), False)):
    cmd = ["uci"] + ["setoption name " + " value ".join(o.rsplit(" ", 1)) for o in options] + [f"annotate {TMP}/q.pgn {TMP}/q.out time 2", "quit"]
    o = subprocess.run([os.environ["SICE_ENGINE"], "--no-ini"], input="\n".join(cmd) + "\n", capture_output=True, text=True, timeout=300).stdout
    good = " annotate: wrote " in o and (" annotate: player Bad games 10 " in o) == line
    check(f"{options[0] if options else 'full strength'}: {'estimate' if line else 'no estimate'}", good, "" if good else o[-300:])
P
finish
