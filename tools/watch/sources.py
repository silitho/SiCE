"""Readers for what the running tests leave on disk. Everything is read only, and only file growth."""

import ast
import json
import math
import os
import re
import subprocess
import sys
import time

import chessmini

STARTED = re.compile(r"^Started game (\d+) of (\d+) \((\S+) vs (\S+)\)")
FINISHED = re.compile(r"^Finished game (\d+) \((\S+) vs (\S+)\): (\S+) \{(.*)\}")
LLR = re.compile(r"^LLR: (\S+) .*?(?:\((-?[\d.]+), (-?[\d.]+)\))?")
TAG = re.compile(r'^\[(\w+) "(.*)"\]$')
RESULTS = ("1-0", "0-1", "1/2-1/2", "*")
KEPT = {"White", "Black", "Result", "Round", "ECO", "Opening", "Termination", "Date", "TimeControl", "FEN",
        "GameId", "GameStartTime"}


class Tail:
    """Returns the complete lines a file has gained since the last call."""

    def __init__(self, path, last_bytes=None):
        self.path, self.last_bytes = path, last_bytes
        self.inode, self.offset, self.rest = None, 0, b""

    def read(self):
        """(lines, restarted). restarted: the file is new or shorter, forget what came before."""
        try:
            st = os.stat(self.path)
        except OSError:
            return [], False
        restarted = st.st_ino != self.inode or st.st_size < self.offset
        if restarted:
            self.inode, self.rest = st.st_ino, b""
            self.offset = max(0, st.st_size - self.last_bytes) if self.last_bytes else 0
        if st.st_size <= self.offset:
            return [], restarted
        with open(self.path, "rb") as f:
            f.seek(self.offset)
            data = self.rest + f.read(st.st_size - self.offset)
        self.offset = st.st_size
        data, _, self.rest = data.rpartition(b"\n")
        return data.decode("utf-8", "replace").split("\n") if data else [], restarted


class PgnFile:
    def __init__(self, path):
        self.tail = Tail(path)
        self.games, self.cur = [], None

    def update(self):
        lines, restarted = self.tail.read()
        if restarted:
            self.games, self.cur = [], None
        for line in lines:
            line = line.rstrip("\r")
            m = TAG.match(line)
            if m:
                if self.cur is None or self.cur["text"]:
                    self.cur = {"tags": {}, "text": []}
                if m.group(1) in KEPT:
                    self.cur["tags"][m.group(1)] = sys.intern(m.group(2))
            elif line and self.cur:
                self.cur["text"].append(line)
                # The result token outside any comment ends the game.
                if line.split()[-1] in RESULTS and line.count("}") >= line.count("{"):
                    self.games.append({"tags": self.cur["tags"], "text": " ".join(self.cur["text"])})
                    self.cur = None


def movetext(text):
    """[(san, [comments], [comments of the variations after it])] of the main line."""
    moves, depth = [], 0
    for token in re.findall(r"\{[^}]*\}|\(|\)|[^\s{}()]+", text):
        if token == "(":
            depth += 1
        elif token == ")":
            depth -= 1
        elif token.startswith("{"):
            if moves:
                moves[-1][2 if depth else 1].append(token[1:-1].strip())
        elif not depth and token not in RESULTS:
            san = re.sub(r"^\d+\.+", "", token)
            if san:
                moves.append((san, [], []))
    return moves


def seconds(clock):
    h, m, s = clock.split(":")
    return int(h) * 3600 + int(m) * 60 + float(s)


def replay(game):
    """Positions of a finished game. Scores are from White's view."""
    tags = game["tags"]
    board = chessmini.Board(tags.get("FEN", chessmini.START))
    plies = [{"fen": board.fen()}]
    error = None
    for san, comments, variations in movetext(game["text"]):
        sign = 1 if board.white else -1
        try:
            move = board.from_san(san)
        except (ValueError, IndexError):
            error = "Zug %s nicht lesbar" % san
            break
        board = board.after(move)
        ply = {"san": san, "fen": board.fen(), "lm": chessmini.name(move[0]) + chessmini.name(move[1])}
        for c in comments:
            # fastchess: {+0.14/17 0.107s}, score from the mover's view, depth 0 = book move
            m = re.match(r"([+-]?(?:M?\d+(?:\.\d+)?))/(\d+) ([\d.]+)s", c)
            if m and m.group(2) != "0":
                text = m.group(1)
                if "M" in text:
                    ply["mate"] = sign * (-1 if text.startswith("-") else 1) * int(text.split("M")[1])
                else:
                    ply["score"] = sign * float(text)
                ply["depth"], ply["time"] = int(m.group(2)), float(m.group(3))
            m = re.search(r"\[%clk ([\d:.]+)\]", c)
            if m:
                ply["clock"] = seconds(m.group(1))
        for c in variations + comments:  # lichess-bot: [%eval 0.23,24], White's view
            m = re.search(r"\[%eval (#?)(-?[\d.]+)(?:,(\d+))?\]", c)
            if m:
                ply["mate" if m.group(1) else "score"] = int(m.group(2)) if m.group(1) else float(m.group(2))
                if m.group(3):
                    ply["depth"] = int(m.group(3))
        plies.append(ply)
    return {"tags": {k: tags[k] for k in ("White", "Black", "Result", "ECO", "Opening", "Termination",
                                          "Round", "Date", "TimeControl") if k in tags},
            "plies": plies, "error": error}


def elo(score):
    score = min(max(score, 1e-6), 1 - 1e-6)
    return -400 * math.log10(1 / score - 1)


def statistics(games, first):
    """W/D/L and Elo of engine `first`, with the 95 % range from game pairs (like fastchess)."""
    win = draw = loss = 0
    pairs, curve = {}, []
    for g in games:
        t = g["tags"]
        result = t.get("Result")
        if result not in RESULTS[:3]:
            continue
        points = {"1-0": 1.0, "0-1": 0.0, "1/2-1/2": 0.5}[result]
        if t.get("Black") == first:
            points = 1 - points
        win, draw, loss = win + (points == 1), draw + (points == 0.5), loss + (points == 0)
        pairs.setdefault(t.get("Round"), []).append(points)
    n = win + draw + loss
    out = {"games": n, "wins": win, "draws": draw, "losses": loss}
    full = [sum(p) / 2 for p in pairs.values() if len(p) == 2]
    if n and len(full) > 1:
        mean = sum(full) / len(full)
        error = 1.959964 * math.sqrt(sum((x - mean) ** 2 for x in full) / len(full) / len(full))
        if 0 < mean < 1:
            out["elo"] = round(elo(mean), 1)
            out["error"] = round((elo(mean + error) - elo(mean - error)) / 2, 1)
    return out


class Run:
    """One fastchess match: a folder with a PGN file and fastchess's console output."""

    def __init__(self, key, folder, pgn, log):
        self.key, self.folder = key, folder
        self.pgn = PgnFile(pgn)
        self.log = Tail(log)
        self.reset()

    def reset(self):
        self.open, self.total, self.first, self.llr = {}, None, None, None
        self.done = False

    def update(self):
        self.pgn.update()
        lines, restarted = self.log.read()
        if restarted:
            self.reset()
        for line in lines:
            m = STARTED.match(line)
            if m:
                number, self.total = int(m.group(1)), int(m.group(2))
                self.open[number] = (m.group(3), m.group(4))
                if number == 1:
                    self.first = m.group(3)
                self.done = False
                continue
            m = FINISHED.match(line)
            if m:
                self.open.pop(int(m.group(1)), None)
                continue
            m = re.match(r"^LLR: (-?[\d.]+)", line)
            if m:
                self.llr = float(m.group(1))
            elif line.startswith(("Finished match", "Saved results")) or " completed - " in line:
                self.done = True

    def load_json(self, name):
        try:
            with open(os.path.join(self.folder, name), encoding="utf-8") as f:
                return json.load(f)
        except (OSError, ValueError):
            return None

    def summary(self, running):
        info, cfg = self.load_json("run.json"), self.load_json("state.json")
        games = self.pgn.games
        first = "new" if info else self.first or (games[0]["tags"].get("White") if games else None)
        names = [first] if first else []
        for g in games[-2:]:
            names += [g["tags"].get(c) for c in ("White", "Black") if g["tags"].get(c) not in names]
        out = {"id": self.key, "running": running, "engines": names, "total": self.total,
               "stats": statistics(games, first), "sprt": None,
               "live": [{"number": n, "white": w, "black": b} for n, (w, b) in sorted(self.open.items())]
               if running else []}
        if info:
            out["new"], out["base"], out["tc"] = info.get("new"), info.get("base"), info.get("tc")
        sprt = (cfg or {}).get("sprt") or {}
        if sprt.get("enabled"):
            a, b = sprt["alpha"], sprt["beta"]
            out["sprt"] = {"elo0": sprt["elo0"], "elo1": sprt["elo1"], "llr": self.llr,
                           "lower": round(math.log(b / (1 - a)), 2), "upper": round(math.log((1 - b) / a), 2)}
        finished = []
        for i in range(len(games) - 1, max(-1, len(games) - 41), -1):
            t = games[i]["tags"]
            finished.append({"n": i, "white": t.get("White"), "black": t.get("Black"),
                             "result": t.get("Result"), "eco": t.get("ECO"), "opening": t.get("Opening")})
        out["finished"] = finished
        return out


def fastchess_processes():
    """[(pgn or config path, pgn path or None)] of the running fastchess processes."""
    out = subprocess.run(["ps", "-axww", "-o", "command="], capture_output=True, text=True).stdout
    found = []
    for line in out.splitlines():
        if not re.match(r"\S*fastchess ", line):
            continue
        m = re.search(r"-config file=(\S+)", line)
        if m:
            found.append(os.path.dirname(m.group(1)))
        m = re.search(r"-pgnout (?:\S+=\S+ )*?file=(\S+)", line)
        if m:
            found.append(os.path.dirname(m.group(1)))
    return found


class Matches:
    """The running matches and the few most recently changed others."""

    def __init__(self, root, max_age_days=3, others=3):
        self.root, self.max_age, self.others = os.path.realpath(root), max_age_days * 86400, others
        self.runs, self.found, self.scanned = {}, {}, 0

    def add(self, folder):
        folder = os.path.realpath(folder)
        if not folder.startswith(self.root + os.sep):
            return
        key = os.path.relpath(folder, self.root)
        # SPSA tuning games are no comparison of two programs; failed starts are of no interest.
        if key in self.runs or "spsa" in key.lower() or "fehlstart" in key.lower():
            return
        for pgn, log in (("games.pgn", "output.txt"), ("match.pgn", "match.log")):
            if os.path.isfile(os.path.join(folder, pgn)):
                self.runs[key] = Run(key, folder, os.path.join(folder, pgn), os.path.join(folder, log))
                return

    def scan(self):
        """Folders with a match, at most three levels below the test folder."""
        def walk(folder, depth):
            try:
                entries = list(os.scandir(folder))
            except OSError:
                return
            for e in entries:
                if e.name in ("match.pgn", "games.pgn") and time.time() - e.stat().st_mtime < self.max_age:
                    self.found[folder] = e.stat().st_mtime
                elif depth and e.is_dir(follow_symlinks=False) and not e.name.startswith(".") \
                        and e.name not in ("build", "src", "external", "docs", "tests", "vibe-logs",
                                           "syzygy", "lichess", "tools", "website", "web"):
                    walk(e.path, depth - 1)
        self.found = {}
        walk(self.root, 3)
        newest = sorted((f for f in self.found if "spsa" not in f.lower() and "fehlstart" not in f.lower()),
                        key=self.found.get, reverse=True)
        return newest[:self.others]

    def state(self):
        folders = {os.path.realpath(f) for f in fastchess_processes()}
        if time.time() - self.scanned > 60:
            self.scanned = time.time()
            keep = set(self.scan()) | folders
            for key, run in list(self.runs.items()):
                if run.folder not in keep:
                    del self.runs[key]
            for f in keep:
                self.add(f)
        for f in folders:
            self.add(f)
        out = []
        for run in list(self.runs.values()):
            run.update()
            running = run.folder in folders
            data = run.summary(running)
            try:
                data["changed"] = os.path.getmtime(run.pgn.tail.path)
            except OSError:
                continue
            out.append(data)
        out.sort(key=lambda r: (not r["running"], -r["changed"]))
        return out


STATS = re.compile(r"\(engine_wrapper\.py:\d+\) INFO (Source|Evaluation|Depth|Nodes|Speed|Pv): (.*)$")


class Bot:
    """The current game of the Lichess bot, from the bot's own debug log. No request leaves this machine."""

    def __init__(self, log, account="silitho"):
        self.tail, self.account = Tail(log, last_bytes=12_000_000), account
        self.reset()

    def reset(self):
        self.games, self.current, self.stats = {}, None, None
        self.cache = (None, [], None)

    def game(self, key):
        return self.games.setdefault(key, {"id": key, "moves": [], "info": {}, "over": False, "curve": {}})

    def update(self):
        lines, restarted = self.tail.read()
        if restarted:
            self.reset()
        for line in lines:
            try:
                self.line(line)
            except (ValueError, SyntaxError, KeyError, TypeError, IndexError):
                pass
        for key in list(self.games)[:-3]:
            if key != self.current:
                del self.games[key]

    def stamp(self, line):
        return time.mktime(time.strptime(line[:19], "%Y-%m-%d %H:%M:%S")) + int(line[20:23]) / 1000

    def line(self, line):
        if " Initial state: {" in line:
            d = ast.literal_eval(line[line.index("{"):])
            self.current = d["id"]
            g = self.game(d["id"])
            g["info"], g["fen"] = d, d.get("initialFen", "startpos")
            self.state(g, d["state"], line)
        elif " Game state: {" in line and self.current:
            self.state(self.game(self.current), ast.literal_eval(line[line.index("{"):]), line)
        elif " Searching for wtime " in line:
            self.current = line.split()[-1]
        elif "(engine_wrapper.py" in line and self.current:
            m = STATS.search(line)
            if not m:
                return
            what, value = m.groups()
            if what == "Source":
                self.stats = {"source": value}
                return
            if self.stats is None:
                return
            # A move without a search (ponder hit, book) keeps the figures of the last search.
            self.stats[what.lower()] = value
            self.game(self.current)["sice"] = self.stats
            if what == "Pv":
                    self.point(self.game(self.current), value)
        elif " Game over" in line and self.current:
            self.game(self.current)["over"] = True

    def point(self, g, pv):
        """Puts SiCE's score on the evaluation curve; the variation starts with its move number."""
        m = re.match(r"(\d+)\.(\.\.)?", pv)
        score = self.stats.get("evaluation")
        if not m or score is None:
            return
        ply = (int(m.group(1)) - 1) * 2 + (2 if m.group(2) else 1)
        g["curve"][ply] = score

    def state(self, g, s, line):
        g["moves"] = s["moves"].split()
        g["clock"] = {"w": s["wtime"] / 1000, "b": s["btime"] / 1000, "at": self.stamp(line)}
        g["status"], g["winner"] = s["status"], s.get("winner")
        if s["status"] not in ("started", "created"):
            g["over"] = True

    def positions(self, g):
        key, plies, board = self.cache
        fen = g.get("fen", "startpos")
        same = key == (g["id"], fen) and len(plies) - 1 <= len(g["moves"]) and \
            all(plies[i + 1]["uci"] == g["moves"][i] for i in range(len(plies) - 1))
        if not same:
            board = chessmini.Board(chessmini.START if fen == "startpos" else fen)
            plies = [{"fen": board.fen()}]
        for uci in g["moves"][len(plies) - 1:]:
            move = board.from_uci(uci)
            san = board.san(move)
            board = board.after(move)
            plies.append({"uci": uci, "san": san, "fen": board.fen(),
                          "lm": chessmini.name(move[0]) + chessmini.name(move[1])})
        self.cache = ((g["id"], fen), plies, board)
        return plies

    def state_json(self):
        self.update()
        g = self.games.get(self.current)
        if not g or "clock" not in g:
            return None
        info = g["info"]
        players = {c: {k: info.get(c, {}).get(k) for k in ("name", "title", "rating")} for c in ("white", "black")}
        black = str(info.get("black", {}).get("id", "")).lower() == self.account
        clock = info.get("clock") or {}
        sign = -1 if black else 1

        def white_view(text):
            if text.startswith("#"):
                return {"mate": sign * int(text[1:])}
            return {"score": sign * float(text)}

        try:
            plies = self.positions(g)
        except (ValueError, IndexError):
            return None
        return {"id": g["id"], "players": players, "sice": "black" if black else "white",
                "speed": info.get("speed"), "rated": info.get("rated"),
                "tc": [clock.get("initial", 0) / 1000, clock.get("increment", 0) / 1000],
                "over": g["over"], "status": g.get("status"), "winner": g.get("winner"),
                "clock": {"w": g["clock"]["w"], "b": g["clock"]["b"],
                          "age": max(0, round(time.time() - g["clock"]["at"], 1))},
                "plies": [{k: p[k] for k in ("san", "lm", "fen") if k in p} for p in plies],
                "search": g.get("sice"),
                "curve": [dict(white_view(v), ply=k) for k, v in sorted(g["curve"].items())]}
