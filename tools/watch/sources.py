"""Readers for what the running tests leave on disk. Everything is read only, and only file growth."""

import ast
import json
import math
import os
import re
import subprocess
import sys
import time

import analysis
import chessmini
from i18n import Msg

STARTED = re.compile(r"^Started game (\d+) of (\d+) \((.+?) vs (.+?)\)")
FINISHED = re.compile(r"^Finished game (\d+) \((.+?) vs (.+?)\): (\S+) \{(.*)\}")
LLR = re.compile(r"^LLR: (\S+) .*?(?:\((-?[\d.]+), (-?[\d.]+)\))?")
TAG = re.compile(r'^\[(\w+) "(.*)"\]$')
RESULTS = ("1-0", "0-1", "1/2-1/2", "*")
KEPT = {"PlyCount", "GameEndTime", "White", "Black", "Result", "Round", "ECO", "Opening", "Termination", "Date", "TimeControl", "FEN",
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
                    text = " ".join(self.cur["text"])
                    count = self.cur["tags"].get("PlyCount", "")
                    plies = int(count) if count.isdigit() else analysis.ply_count(text)
                    self.games.append({"tags": self.cur["tags"], "text": text, "plies": plies})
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
            error = Msg("Zug %s nicht lesbar", san)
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


class Run:
    """One fastchess match: a folder with a PGN file and fastchess's console output."""

    def __init__(self, key, folder, pgn, log):
        self.key, self.folder = key, folder
        self.pgn = PgnFile(pgn)
        self.log = Tail(log)
        import livelog  # imports this module
        self.engine_log = livelog.LiveLog(os.path.join(folder, "live.log" if os.path.isfile(
            os.path.join(folder, "live.log")) else "fastchess.log"))
        self.tally = None
        self.samples = []
        self.reset()

    def reset(self):
        self.open, self.total, self.first, self.llr = {}, None, None, None
        self.llr_curve, self.report_games, self.starts, self.lines = [], None, 0, 0
        self.problems, self.how = {}, {}

    def update(self):
        self.pgn.update()
        lines, restarted = self.log.read()
        if restarted:
            self.reset()
        for line in lines:
            self.lines += 1
            m = STARTED.match(line)
            if m:
                number, self.total = int(m.group(1)), int(m.group(2))
                self.open[number] = (m.group(3), m.group(4))
                if number == 1:
                    self.first = m.group(3)
                continue
            m = FINISHED.match(line)
            if m:
                self.open.pop(int(m.group(1)), None)
                how = analysis.ending([m.group(5)], None)
                self.how[how] = self.how.get(how, 0) + 1
                bad = analysis.problem(m.group(5))
                if bad:
                    engine = m.group(2) if bad[1] == "white" else m.group(3)
                    self.problems[(bad[0], engine)] = self.problems.get((bad[0], engine), 0) + 1
                continue
            if line.startswith("Indexing opening suite"):
                self.starts += 1
            m = re.match(r"^Games: (\d+), ", line)
            if m:
                self.report_games = int(m.group(1))
            m = re.match(r"^LLR: (-?[\d.]+)", line)
            if m:
                self.llr = float(m.group(1))
                if self.report_games:
                    self.llr_curve.append([self.report_games, self.llr])

    def load_json(self, name):
        try:
            with open(os.path.join(self.folder, name), encoding="utf-8") as f:
                return json.load(f)
        except (OSError, ValueError):
            return None

    def count(self):
        games = self.pgn.games
        info = self.load_json("run.json")
        first = "new" if info else self.first or (games[0]["tags"].get("White") if games else None)
        if not self.tally or self.tally.first != first or self.tally.count > len(games):
            self.tally = analysis.Tally(first)
        for game in games[self.tally.count:]:
            self.tally.add(game)
        return info, first

    def pace(self, age, sprt):
        """Games per minute and the time left, from whatever the run has stored."""
        t, games = self.tally, sum(self.tally.wdl)
        rate = basis = None
        if len(t.ends) > 1 and t.ends[-1] > t.ends[0]:
            rate, basis = 60 * (len(t.ends) - 1) / (t.ends[-1] - t.ends[0]), Msg("Endzeiten der letzten Partien")
        elif age is not None:
            now = time.time()
            self.samples = [x for x in self.samples if now - x[0] < 1800 and x[1] <= games] + [(now, games)]
            if now - self.samples[0][0] >= 180 and games > self.samples[0][1]:
                rate = 60 * (games - self.samples[0][1]) / (now - self.samples[0][0])
                basis = Msg("von dieser Seite beobachtet")
            elif self.starts == 1 and age > 60 and games:
                rate, basis = 60 * games / age, Msg("seit dem Start von fastchess")
        elif games and self.starts == 1:
            try:  # sprt.py writes run.json when the run is created
                seconds_run = os.path.getmtime(self.pgn.tail.path) - os.path.getmtime(
                    os.path.join(self.folder, "run.json"))
                if seconds_run > 60:
                    rate, basis = 60 * games / seconds_run, Msg("Start bis letzte Partie")
            except OSError:
                pass
        out = {"per_minute": round(rate, 1) if rate else None, "basis": basis}
        total = self.total
        if rate and age is not None and total and total > games:
            out["remaining_minutes"] = round((total - games) / rate)
            out["end"] = round(time.time() + 60 * (total - games) / rate)
            out["at_latest"] = bool(sprt)
        return out

    def timing(self, cfg, age, sprt):
        """Time control, real start and end, and the measured seconds one game takes."""
        engines = (cfg or {}).get("engines") or [{}]
        tc = engines[0].get("limit", {}).get("tc", {})
        conc = (cfg or {}).get("concurrency")
        games = self.pgn.games
        resumed = self.starts > 1
        first = analysis.stamp(games[0]["tags"].get("GameStartTime")) if games else None
        last = self.tally.last_end
        try:  # sprt.py: run.json is written when the run is created, the PGN grows until the last game
            if not first:
                first = os.path.getmtime(os.path.join(self.folder, "run.json"))
            if not last and games:
                last = os.path.getmtime(self.pgn.tail.path)
        except OSError:
            pass
        per_minute = None
        ends = self.tally.ends
        if len(ends) > 20 and ends[-1] > ends[0]:
            per_minute = 60 * (len(ends) - 1) / (ends[-1] - ends[0])
        elif not resumed and first and last and last - first > 300 and age is None:
            per_minute = 60 * len(games) / (last - first)
        return {"base": tc["time"] / 1000 if tc.get("time") else None, "inc": tc.get("increment", 0) / 1000,
                "concurrency": conc, "adjudication": bool(((cfg or {}).get("draw") or {}).get("enabled")),
                "started": first, "ended": last if age is None else None, "resumed": resumed,
                "seconds_per_game": conc * 60 / per_minute if conc and per_minute else None}

    def conditions(self, info, cfg):
        """[[label, value]] as far as the run's files say; file names without their folders."""
        rows = []
        engines = (cfg or {}).get("engines") or []
        if info:
            rows += [[Msg("Neu"), Msg("%s (Programm %s)", info.get("new"), str(info.get("new_sha256"))[:12])],
                     [Msg("Vergleich"), Msg("%s (Programm %s)", info.get("base"), str(info.get("base_sha256"))[:12])]]
        if engines:
            tc = engines[0].get("limit", {}).get("tc", {})
            if tc.get("time"):
                rows.append([Msg("Bedenkzeit"), "%g s + %g s" % (tc["time"] / 1000, tc.get("increment", 0) / 1000)])
            options = [{k: os.path.basename(v) for k, v in e.get("options", [])} for e in engines]
            for name in sorted(set().union(*options)):
                values = [o.get(name, "–") for o in options]
                rows.append([name, values[0] if len(set(values)) == 1 else " / ".join(
                    "%s: %s" % (e.get("name"), v) for e, v in zip(engines, values))])
        if cfg:
            opening = (cfg.get("opening") or {}).get("file")
            rows.append([Msg("Eröffnungen"), os.path.basename(opening) if opening else Msg("keine Datei (Buch der Engines)")])
            if cfg.get("concurrency"):
                rows.append([Msg("Gleichzeitige Partien"), str(cfg["concurrency"])])
            if "draw" in cfg:
                rows.append([Msg("Vorzeitige Wertung"), Msg("Remis und Aufgabe durch fastchess")
                             if cfg["draw"].get("enabled") or cfg.get("resign", {}).get("enabled") else Msg("aus")])
            sprt = cfg.get("sprt") or {}
            if sprt.get("enabled"):
                rows.append(["SPRT", Msg("[%g, %g] normalisierte Elo, alpha %g, beta %g",
                                 sprt["elo0"], sprt["elo1"], sprt["alpha"], sprt["beta"])])
        return rows

    def summary(self, age):
        """age: seconds fastchess has been running, None if it is not."""
        running = age is not None
        info, first = self.count()
        cfg = self.load_json("state.json") or self.load_json("config.json")
        games = self.pgn.games
        names = [first] if first else []
        for g in games[-2:]:
            names += [g["tags"].get(c) for c in ("White", "Black") if g["tags"].get(c) not in names]
        sprt = (cfg or {}).get("sprt") or {}
        out = {"id": self.key, "running": running, "engines": names, "total": self.total,
               "stats": self.tally.statistics(), "sprt": None,
               "live": []}
        if running:
            self.engine_log.update()
            out["live"] = [{"number": n, "white": w, "black": b, **(self.engine_log.state(n) or {})}
                           for n, (w, b) in sorted(self.open.items())]
        if info:
            out["new"], out["base"], out["tc"] = info.get("new"), info.get("base"), info.get("tc")
            out["title"], out["text"] = info.get("title"), info.get("text")
            new, base = info.get("new_rev") or {}, info.get("base_rev") or {}
            if new.get("commit") and base.get("commit") and new["commit"] != base["commit"]:
                out["code"] = {"new": new["commit"], "base": base["commit"],
                               "dirty": bool(new.get("dirty") or base.get("dirty"))}
        if sprt.get("enabled"):
            a, b = sprt["alpha"], sprt["beta"]
            out["sprt"] = {"elo0": sprt["elo0"], "elo1": sprt["elo1"], "llr": self.llr,
                           "lower": round(math.log(b / (1 - a)), 2), "upper": round(math.log((1 - b) / a), 2)}
            if out["total"] is None and cfg.get("rounds"):
                out["total"] = 2 * cfg["rounds"]
        out["pace"] = self.pace(age, out["sprt"])
        out["problems"] = {"checked": self.lines > 0,
                           "list": [{"kind": k, "engine": e, "count": n}
                                    for (k, e), n in sorted(self.problems.items())]}
        out["conditions"] = self.conditions(info, cfg)
        out["timing"] = self.timing(cfg, age, out["sprt"])
        curve = analysis.thin(self.tally.curve)
        out["history"] = {"elo": curve, "llr": analysis.thin(self.llr_curve)}
        out["breakdown"] = self.tally.breakdown()
        out["striking"] = self.tally.striking()
        out["search"] = self.tally.engines()
        out["clock_use"] = self.tally.clock_use()
        # sprt.py's older PGN files carry no comments; the console output has the reasons.
        if self.how and sum(self.how.values()) > self.tally.how.get("unbekannt", 0) * 0.5 \
                and self.tally.how.get("unbekannt", 0) > sum(self.tally.how.values()) * 0.5:
            out["breakdown"]["how"] = sorted(self.how.items(), key=lambda kv: -kv[1])
        finished = []
        for i in range(len(games) - 1, max(-1, len(games) - 41), -1):
            t = games[i]["tags"]
            finished.append({"n": i, "white": t.get("White"), "black": t.get("Black"),
                             "result": t.get("Result"), "eco": t.get("ECO"), "opening": t.get("Opening")})
        out["finished"] = finished
        return out


def fastchess_processes(found):
    """{match folder: seconds running} of the running fastchess processes."""
    folders = {}
    for line in found.splitlines():
        parts = line.split(None, 1)
        if len(parts) < 2 or not re.match(r"\S*fastchess ", parts[1]):
            continue
        clock = [int(x) for x in re.split("[-:]", parts[0])]
        age = sum(v * f for v, f in zip(reversed(clock), (1, 60, 3600, 86400)))
        for pattern in (r"-config file=(\S+)", r"-pgnout (?:\S+=\S+ )*?file=(\S+)"):
            m = re.search(pattern, parts[1])
            if m:
                folders[os.path.realpath(os.path.dirname(m.group(1)))] = age
    return folders


SKIP = ("build", "src", "external", "docs", "tests", "vibe-logs", "syzygy", "lichess", "tools", "website", "web")


class Matches:
    """The running matches and the few most recently changed others; all of them for the archive."""

    def __init__(self, root, cache=None, max_age_days=3, others=3):
        self.root, self.max_age, self.others = os.path.realpath(root), max_age_days * 86400, others
        self.runs, self.scanned, self.old = {}, 0, {}
        self.waiting = []  # runs set up with "sprt.py start --dry-run", not started yet
        self.cache_file, self.cache = cache, {}
        if cache:
            try:
                with open(cache, encoding="utf-8") as f:
                    self.cache = json.load(f)
            except (OSError, ValueError):
                pass

    def make(self, folder, running=False):
        """running: also a match that has not finished its first game."""
        for pgn, log in (("games.pgn", "output.txt"), ("match.pgn", "match.log")):
            path = os.path.join(folder, pgn)
            if os.path.isfile(path) and (running or os.path.getsize(path)):
                return Run(os.path.relpath(folder, self.root), folder, path, os.path.join(folder, log))
        return None

    def find(self):
        """{folder: time of the last game} of every match, at most four levels below the test folder."""
        found, waiting = {}, []

        def walk(folder, depth):
            try:
                entries = list(os.scandir(folder))
            except OSError:
                return
            for e in entries:
                if e.name in ("match.pgn", "games.pgn") and e.stat().st_size:
                    found[folder] = e.stat().st_mtime
                elif depth and e.is_dir(follow_symlinks=False) and not e.name.startswith(".") and e.name not in SKIP:
                    walk(e.path, depth - 1)
                elif e.name == "run.json" and time.time() - e.stat().st_mtime < 7 * 86400:
                    waiting.append(folder)
        walk(self.root, 4)
        self.waiting = sorted((self.prepared(f) for f in waiting if f not in found and "fehlstart" not in f.lower()),
                              key=lambda r: r["created"])
        return found

    def prepared(self, folder):
        try:
            with open(os.path.join(folder, "run.json"), encoding="utf-8") as f:
                info = json.load(f)
            created = os.path.getmtime(os.path.join(folder, "run.json"))
        except (OSError, ValueError):
            info, created = {}, 0
        return {"id": os.path.relpath(folder, self.root), "created": created,
                "title": info.get("title"), "text": info.get("text")}

    def state(self, processes, now_measuring):
        folders = {f: age for f, age in fastchess_processes(processes).items() if f.startswith(self.root + os.sep)}
        if time.time() - self.scanned > 60:
            self.scanned = time.time()
            found = self.find()
            recent = sorted((f for f in found if time.time() - found[f] < self.max_age
                             and "spsa" not in f.lower() and "fehlstart" not in f.lower()),
                            key=found.get, reverse=True)[:self.others]
            keep = set(recent) | set(folders)
            for key, run in list(self.runs.items()):
                if run.folder not in keep:
                    del self.runs[key]
        else:
            keep = set(folders)
        for folder in keep:
            key = os.path.relpath(folder, self.root)
            # Reading a whole old match is work; it waits while the speed is being measured.
            if key not in self.runs and (folder in folders or not now_measuring):
                run = self.make(folder, folder in folders)
                if run:
                    self.runs[key] = run
        out = []
        for run in list(self.runs.values()):
            run.update()
            data = run.summary(folders.get(run.folder))
            try:
                data["changed"] = os.path.getmtime(run.pgn.tail.path)
            except OSError:
                continue
            out.append(data)
        out.sort(key=lambda r: (not r["running"], -r["changed"]))
        return out

    def get(self, key):
        """A run by its key, loaded on demand for the archive; None if there is no such match."""
        if key in self.runs:
            return self.runs[key]
        if key not in self.old:
            folder = next((f for f in self.find() if os.path.relpath(f, self.root) == key), None)
            run = folder and self.make(folder)
            if not run:
                return None
            while len(self.old) >= 2:
                del self.old[next(iter(self.old))]
            self.old[key] = run
        self.old[key].update()
        return self.old[key]

    def archive(self, now_measuring):
        """One line per match ever stored below the test folder. Figures are kept until the file changes."""
        out, changed = [], False
        for folder, stamp in sorted(self.find().items(), key=lambda kv: -kv[1]):
            key = os.path.relpath(folder, self.root)
            entry = self.cache.get(key)
            if not entry or entry.get("changed") != stamp or "timing" not in entry:
                if now_measuring:
                    out.append({"id": key, "changed": stamp, "pending": True})
                    continue
                run = self.make(folder)
                if not run:
                    continue
                run.update()
                data = run.summary(None)
                entry = {"id": key, "changed": stamp, "engines": data["engines"], "new": data.get("new"),
                         "title": data.get("title"), "timing": data["timing"], "total": data["total"],
                         "base": data.get("base"), "sprt": data["sprt"],
                         "stats": {k: v for k, v in data["stats"].items() if k != "penta"}}
                self.cache[key], changed = entry, True
            out.append(entry)
        if changed and self.cache_file:
            with open(self.cache_file, "w", encoding="utf-8") as f:
                json.dump(self.cache, f)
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
