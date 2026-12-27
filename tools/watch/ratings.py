"""A rating list over every stored game, computed by Ordo (https://github.com/michiguel/Ordo, GPL 3).

Ordo is not part of SiCE: it is run as a program if it is there. Only finished PGN files are read."""

import csv
import json
import os
import re
import shutil
import subprocess
import tempfile
import threading
import time

TAG = re.compile(r'^\[(White|Black|Result) "(.*)"\]')
RESULTS = ("1-0", "0-1", "1/2-1/2")


def names(folder):
    """{"new": player, "base": player} for a run of sprt.py: one player per program."""
    try:
        with open(os.path.join(folder, "run.json"), encoding="utf-8") as f:
            info = json.load(f)
    except (OSError, ValueError):
        return {}
    out = {}
    for side in ("new", "base"):
        name, rev = info.get(side), info.get(side + "_rev") or {}
        mark = rev.get("commit", "")[:7] + ("+" if rev.get("dirty") else "") or str(info.get(side + "_sha256", ""))[:7]
        if name and mark:
            out[side] = "%s (%s)" % (name, mark)
    return out


def count(path):
    """{(white, black, result): games} of one PGN file."""
    out, tags = {}, {}
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            m = TAG.match(line)
            if m:
                tags[m.group(1)] = m.group(2)
                if len(tags) == 3:
                    if tags["Result"] in RESULTS:
                        key = (tags["White"], tags["Black"], tags["Result"])
                        out[key] = out.get(key, 0) + 1
                    tags = {}
    return out


def largest_group(games):
    """The players of the biggest set in which everyone has, directly or through others, taken points
    from everyone else. Only there do ratings exist: a program that only won or only lost has none,
    and Ordo may loop forever on such games."""
    beat, lost, played = {}, {}, {}
    for (white, black, result), n in games.items():
        for player, other, took in ((white, black, result != "0-1"), (black, white, result != "1-0")):
            played[player] = played.get(player, 0) + n
            if took:
                beat.setdefault(player, set()).add(other)
                lost.setdefault(other, set()).add(player)

    def reach(start, edges):
        seen, todo = {start}, [start]
        while todo:
            for other in edges.get(todo.pop(), ()):
                if other not in seen:
                    seen.add(other)
                    todo.append(other)
        return seen

    groups, done = [], set()
    for player in sorted(played):
        if player not in done:
            group = reach(player, beat) & reach(player, lost)
            done |= group
            groups.append(group)
    return max(groups, key=lambda g: (len(g) > 1, sum(played[p] for p in g))) if groups else set()


class Ratings:
    def __init__(self, program=None, root=".", every=600):
        fallback = os.path.join(root, "tools", "Ordo", "ordo")
        self.program = program or shutil.which("ordo") or (fallback if os.path.isfile(fallback) else None)
        self.every, self.cache, self.stamps = every, {}, None
        self.result, self.started, self.thread = None, 0, None
        self.child, self.stopped = None, False

    def stop(self):
        """Ends a running Ordo, so that it does not outlive the server."""
        self.stopped = True
        if self.child and self.child.poll() is None:
            self.child.kill()
            self.child.wait()

    def run(self, command):
        if self.stopped:
            raise OSError("stopped")
        self.child = subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            if self.child.wait(timeout=600):
                raise OSError("Ordo failed")
        finally:
            if self.child.poll() is None:
                self.child.kill()
                self.child.wait()

    def state(self, folders, now_measuring):
        """The latest list; a new one is computed aside at most every 10 minutes. None without Ordo."""
        if not self.program:
            return None
        due = time.time() - self.started >= self.every and not (self.thread and self.thread.is_alive())
        if due and not now_measuring:
            self.started = time.time()
            self.thread = threading.Thread(target=self.compute, args=(list(folders),), daemon=True)
            self.thread.start()
        return self.result

    def compute(self, folders):
        games, order, stamps = {}, {}, []
        for folder in folders:
            for pgn in ("games.pgn", "match.pgn"):
                path = os.path.join(folder, pgn)
                try:
                    st = os.stat(path)
                    if (path not in self.cache or self.cache[path][0] != st.st_size):
                        self.cache[path] = (st.st_size, count(path))
                except OSError:
                    continue
                stamps.append((path, st.st_size))
                named = names(folder)
                for (white, black, result), n in self.cache[path][1].items():
                    white, black = named.get(white, white), named.get(black, black)
                    # "new" and "base" without a run.json say nothing about which program played.
                    if white == black or {white, black} & {"new", "base"}:
                        continue
                    games[(white, black, result)] = games.get((white, black, result), 0) + n
                    for player in (white, black):
                        order[player] = min(order.get(player, st.st_mtime), st.st_mtime)
                break
        if sorted(stamps) == self.stamps:
            return
        group = largest_group(games)
        if len(group) < 2:
            return
        anchor = min(group, key=lambda p: (order[p], p))
        with tempfile.TemporaryDirectory() as tmp:
            pgn, out = os.path.join(tmp, "all.pgn"), os.path.join(tmp, "list.csv")
            with open(pgn, "w", encoding="utf-8") as f:
                for (white, black, result), n in games.items():
                    if white in group and black in group:
                        f.write(('[White "%s"]\n[Black "%s"]\n[Result "%s"]\n\n%s\n\n'
                                 % (white, black, result, result)) * n)
            try:
                self.run(["nice", "-n", "15", self.program, "-q", "-G", "-W", "-D", "-a", "0", "-A", anchor,
                          "-s", "100", "-p", pgn, "-c", out])
                with open(out, encoding="utf-8", newline="") as f:
                    rows = list(csv.DictReader(f))
                players = [{"name": r["PLAYER"], "rating": float(r["RATING"]),
                            "error": None if r["ERROR"] == "-" else float(r["ERROR"]),
                            "games": int(r["PLAYED"]), "percent": float(r["(%)"])} for r in rows]
            except (OSError, subprocess.SubprocessError, KeyError, ValueError):
                return
        self.stamps = sorted(stamps)
        self.result = {"players": players, "anchor": anchor, "left_out": len(order) - len(group),
                       "time": time.time()}
