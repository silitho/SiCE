#!/usr/bin/env python3
"""Spectator page for the SiCE tests, for the home network only (ME-445).

    nice -n 15 python3 tools/watch/server.py --root <test folder> [--queue queue.json] [--port 8765]

Reads the files the tests write anyway. It starts no engine and changes nothing.
"""

import argparse
import ipaddress
import json
import os
import re
import signal
import socketserver
import subprocess
import sys
import textwrap
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

import balance
import events
import machine
import openings
import queueplan
import ratings
import tuning
import sources
from i18n import LANGUAGES, translate

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = os.path.join(HERE, os.pardir, os.pardir, "website", "src")


class Watch:
    def __init__(self, a):
        self.matches = sources.Matches(a.root, a.cache)
        self.tunings = tuning.Tunings(self.matches.root)
        self.ratings = ratings.Ratings(a.ordo, self.matches.root)
        self.balance = balance.Balance()
        beside = os.path.dirname(os.path.abspath(a.cache)) if a.cache else None
        self.events = events.Events(sources.Matches(a.root), tuning.Tunings(self.matches.root),
                                    a.events or (beside and os.path.join(beside, "events.json")))
        self.bot = sources.Bot(a.bot_log or os.path.join(
            a.root, "lichess", "lichess-bot", "lichess_bot_auto_logs", "lichess-bot.log"))
        self.lichess = sources.PgnFile(a.bot_pgn or os.path.join(a.root, "lichess", "partien", "Silitho games.pgn"))
        self.queue = a.queue
        self.lock = threading.Lock()
        self.at, self.data, self.bodies = 0, None, {}
        self.games = {}
        pieces = {}
        with open(os.path.join(SITE, "pieces.py"), encoding="utf-8") as f:
            exec(f.read(), pieces)
        self.symbols = "".join('<symbol id="%s" viewBox="0 0 100 100">%s</symbol>' % kv for kv in pieces["pc"].items())

    def read_queue(self):
        if not self.queue:
            return None
        try:
            with open(self.queue, encoding="utf-8") as f:
                data = json.load(f)
            data["changed"] = os.path.getmtime(self.queue)
            return data
        except (OSError, ValueError):
            return None

    def state(self, lang="de"):
        """The whole page as JSON, rebuilt at most every 2 seconds and only when somebody asks."""
        with self.lock:
            if time.time() - self.at >= 2:
                self.lichess.update()
                games = self.lichess.games
                finished = []
                for i in range(len(games) - 1, max(-1, len(games) - 21), -1):
                    t = games[i]["tags"]
                    finished.append({"n": i, "white": t.get("White"), "black": t.get("Black"),
                                     "result": t.get("Result"), "eco": t.get("ECO"), "opening": t.get("Opening")})
                found = machine.processes()
                host = machine.state(found)
                processes = subprocess.run(["ps", "-axww", "-o", "etime=,command="], capture_output=True,
                                           text=True).stdout
                runs = self.matches.state(processes, host["measuring"])
                history = self.matches.archive(host["measuring"])  # also finds the prepared runs
                tunings = self.tunings.state()
                progress = self.progress(history)
                folders = [os.path.join(self.matches.root, r["id"]) for r in history
                           if "spsa" not in r["id"].lower() and "fehlstart" not in r["id"].lower()]
                rated = self.ratings.state(folders, host["measuring"])
                balanced = self.balance.state(folders, host["measuring"])
                queue = queueplan.plan(self.read_queue(), self.matches.root, runs, history, host["measuring"],
                                       self.matches.waiting, tunings)
                self.data = {"time": time.time(), "bot": self.bot.state_json(), "machine": host,
                                        "runs": runs,
                                        "lichess": finished,
                                        "queue": queue, "tuning": tunings,
                                        "progress": progress, "ratings": rated, "balance": balanced,
                                        "events": self.events.messages()}
                self.at, self.bodies = time.time(), {}
            if lang not in self.bodies:
                self.bodies[lang] = encode(self.data, lang)
            return self.bodies[lang]

    def titles(self, rows):
        names = {q.get("folder"): q.get("title") for q in (self.read_queue() or {}).get("items", [])}
        for row in rows:
            for folder, title in names.items():
                if folder and (row["id"] == folder or row["id"].startswith(folder + "/")):
                    row["title"] = title
        return rows

    def progress(self, history):
        """Every SPRT that has been stored, oldest first: what was tried and what it measured."""
        rows = [dict(r) for r in history if r.get("sprt") and not r.get("pending") and r["stats"].get("elo") is not None
                and "fehlstart" not in r["id"].lower() and "spsa" not in r["id"].lower()]
        out = []
        for r in sorted(self.titles(rows), key=lambda r: r["changed"]):
            llr, p = r["sprt"].get("llr"), r["sprt"]
            verdict = None if llr is None else "angenommen" if llr >= p["upper"] else \
                "abgelehnt" if llr <= p["lower"] else None
            out.append({"id": r["id"], "title": r.get("title"), "date": r["changed"], "games": r["stats"]["games"],
                        "elo": r["stats"]["elo"], "error": r["stats"]["error"], "verdict": verdict})
        return out

    def archive(self):
        with self.lock:
            rows = self.matches.archive(machine.measuring(machine.processes()))
            self.titles(rows)
            return json.dumps({"runs": rows}, ensure_ascii=False).encode()

    def pgn(self, key, n=None):
        """(file name, bytes) of a match's PGN, or of one game of it."""
        with self.lock:
            if key == "lichess":
                source = self.lichess
            else:
                match = self.matches.get(key)
                source = match and match.pgn
            if not source:
                return None
            name = re.sub(r"[^A-Za-z0-9._-]+", "_", key).strip("._") or "partien"
            if n is None:
                try:
                    with open(source.tail.path, "rb") as f:
                        return name + ".pgn", f.read()
                except OSError:
                    return None
            if not 0 <= n < len(source.games):
                return None
            game = source.games[n]
            tags = dict(game["tags"])
            if "FEN" in tags:
                tags["SetUp"] = "1"
            head = "".join('[%s "%s"]\n' % kv for kv in tags.items())
            return "%s_%d.pgn" % (name, n + 1), (head + "\n" + textwrap.fill(
                game["text"], 100, break_long_words=False, break_on_hyphens=False) + "\n").encode()

    def run(self, key, lang="de"):
        with self.lock:
            run = self.matches.get(key)
            if not run:
                return None
            data = run.summary(None)
            data["changed"] = os.path.getmtime(run.pgn.tail.path)
            return encode(data, lang)

    def game(self, run, n, lang="de"):
        with self.lock:
            if run == "lichess":
                games = self.lichess.games
            else:
                match = self.matches.get(run)
                if not match:
                    return None
                games = match.pgn.games
            if not 0 <= n < len(games):
                return None
            key = (run, n, games[n]["tags"].get("GameStartTime") or games[n]["tags"].get("GameId"))
            if key not in self.games:
                if len(self.games) > 50:
                    self.games.clear()
                data = sources.replay(games[n])
                if not data["tags"].get("Opening") and games[n]["tags"].get("FEN"):
                    data["near"] = openings.label(games[n]["tags"]["FEN"])
                self.games[key] = data
            return encode(self.games[key], lang)


def encode(data, lang):
    return json.dumps(translate(data, lang), ensure_ascii=False).encode()


def local(address):
    ip = ipaddress.ip_address(address.split("%")[0])
    ip = getattr(ip, "ipv4_mapped", None) or ip
    return ip.is_private or ip.is_loopback or ip.is_link_local


class Handler(BaseHTTPRequestHandler):
    FILES = {"/": (HERE, "static/index.html", "text/html"),
             "/watch.js": (HERE, "static/watch.js", "text/javascript"),
             "/watch.css": (HERE, "static/watch.css", "text/css"),
             "/style.css": (SITE, "style.css", "text/css"),
             "/favicon.svg": (SITE, "favicon.svg", "image/svg+xml")}

    def do_GET(self):
        if not local(self.client_address[0]):
            return self.send_error(403)
        url = urlsplit(self.path)
        watch = self.server.watch
        lang = parse_qs(url.query).get("lang", ["de"])[0]
        lang = lang if lang in LANGUAGES else "de"
        if url.path == "/api/state":
            return self.reply(watch.state(lang), "application/json")
        if url.path == "/api/archive":
            return self.reply(watch.archive(), "application/json")
        if url.path == "/api/run":
            body = watch.run(parse_qs(url.query).get("id", [""])[0], lang)
            return self.reply(body, "application/json") if body else self.send_error(404)
        if url.path == "/api/pgn":
            q = parse_qs(url.query)
            try:
                found = watch.pgn(q["run"][0], int(q["n"][0]) if "n" in q else None)
            except (KeyError, ValueError):
                found = None
            return self.reply(found[1], "application/x-chess-pgn", found[0]) if found else self.send_error(404)
        if url.path == "/api/game":
            q = parse_qs(url.query)
            try:
                body = watch.game(q["run"][0], int(q["n"][0]), lang)
            except (KeyError, ValueError):
                body = None
            return self.reply(body, "application/json") if body else self.send_error(404)
        if url.path in self.FILES:
            folder, name, kind = self.FILES[url.path]
            with open(os.path.join(folder, name), "rb") as f:
                body = f.read()
            if url.path == "/":
                body = body.replace(b"{{symbols}}", watch.symbols.encode())
            return self.reply(body, kind)
        self.send_error(404)

    def reply(self, body, kind, download=None):
        self.send_response(200)
        if download:
            self.send_header("Content-Disposition", 'attachment; filename="%s"' % download)
        self.send_header("Content-Type", kind + "; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Security-Policy", "default-src 'self'; style-src 'self' 'unsafe-inline'")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


class Server(ThreadingHTTPServer):
    def server_bind(self):
        # HTTPServer looks up the computer's name here: on macOS that takes about 35 seconds and asks
        # for access to the local network. The name is not used.
        socketserver.TCPServer.server_bind(self)
        self.server_name, self.server_port = self.server_address[:2]


def main():
    p = argparse.ArgumentParser(description="Spectator page for the SiCE tests (home network only).")
    p.add_argument("--root", required=True, help="test folder with the match folders and lichess/")
    p.add_argument("--port", type=int, default=8765)
    p.add_argument("--queue", help="JSON file with the planned tests, see queue.example.json")
    p.add_argument("--cache", help="file that keeps the figures of old matches for the archive")
    p.add_argument("--bot-log", help="default: the lichess-bot debug log below --root")
    p.add_argument("--bot-pgn", help="default: the bot's collected games below --root")
    p.add_argument("--ordo", help="Ordo program for the rating list; default: PATH, then tools/Ordo below --root")
    p.add_argument("--events", help="file that keeps the messages; default: beside --cache")
    a = p.parse_args()
    server = Server(("0.0.0.0", a.port), Handler)
    server.watch = Watch(a)
    server.watch.events.start()
    print("http://localhost:%d/" % a.port, flush=True)
    for name in ("SIGTERM", "SIGHUP"):
        if hasattr(signal, name) and signal.getsignal(getattr(signal, name)) != signal.SIG_IGN:
            signal.signal(getattr(signal, name), lambda *_: sys.exit(0))
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.watch.ratings.stop()


if __name__ == "__main__":
    main()
