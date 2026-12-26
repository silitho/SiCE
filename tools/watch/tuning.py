"""The course of the parameters in an SPSA tuning, from the console output of tools/spsa/spsa.py (ME-459)."""

import os
import re
import time

import sources

LINE = re.compile(r"^iteration (\d+)/(\d+): score \S+\s+(.*)$")
VALUE = re.compile(r"(\w+)=(-?[\d.]+)")
RUNNING = 15 * 60  # seconds without a new line until a tuning counts as stopped
POINTS = 100


class Log:
    def __init__(self, path):
        self.tail = sources.Tail(path)
        self.reset()

    def reset(self):
        self.iteration = self.total = 0
        self.history = {}

    def update(self):
        lines, restarted = self.tail.read()
        if restarted:
            self.reset()
        for line in lines:
            m = LINE.match(line)
            if not m:
                continue
            self.iteration, self.total = int(m.group(1)), int(m.group(2))
            for name, value in VALUE.findall(m.group(3)):
                self.history.setdefault(name, []).append([self.iteration, float(value)])


def thin(points):
    step = max(1, len(points) // POINTS)
    return points[::step] + ([points[-1]] if (len(points) - 1) % step else [])


class Tunings:
    def __init__(self, root):
        self.root, self.logs, self.checked, self.scanned = root, {}, {}, 0

    def scan(self):
        def walk(folder, depth):
            try:
                entries = list(os.scandir(folder))
            except OSError:
                return
            for e in entries:
                if e.is_dir(follow_symlinks=False):
                    if depth and not e.name.startswith(".") and e.name not in sources.SKIP:
                        walk(e.path, depth - 1)
                elif e.name.endswith((".log", ".txt", ".out")) and e.name != "fastchess.log" and e.path not in self.logs:
                    st = e.stat()
                    if self.checked.get(e.path) == st.st_size or not st.st_size:
                        continue
                    self.checked[e.path] = st.st_size
                    with open(e.path, "rb") as f:
                        head = f.read(8192).decode("utf-8", "replace")
                    if any(LINE.match(line) for line in head.split("\n")):
                        self.logs[e.path] = Log(e.path)
        walk(self.root, 4)

    def state(self):
        """Running tunings and the latest finished one, newest first."""
        if time.time() - self.scanned > 60:
            self.scanned = time.time()
            self.scan()
        found = []
        for path, log in self.logs.items():
            try:
                st = os.stat(path)
            except OSError:
                continue
            found.append((st.st_mtime, getattr(st, "st_birthtime", None), path, log))
        found.sort(key=lambda x: -x[0])
        out, finished = [], 0
        for changed, born, path, log in found:
            running = time.time() - changed < RUNNING
            if not running:
                finished += 1
                if finished > 1:
                    continue
            log.update()
            if not log.history:
                continue
            running = running and log.iteration < log.total
            left = None
            if running and born and log.iteration > 20 and changed - born > 60:
                left = round((log.total - log.iteration) * (changed - born) / log.iteration / 60)
            name = os.path.relpath(path, self.root)
            out.append({"id": name, "running": running, "iteration": log.iteration, "total": log.total,
                        "changed": changed, "remaining_minutes": left,
                        "params": [{"name": n, "start": p[0][1], "now": p[-1][1], "points": thin(p)}
                                   for n, p in sorted(log.history.items())]})
        return out
