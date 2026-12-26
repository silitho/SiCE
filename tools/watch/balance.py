"""How the start positions of all stored games turned out: which are almost always drawn, which are one-sided."""

import os
import re
import threading
import time

import openings

TAG = re.compile(r'^\[(FEN|Result) "(.*)"\]')
COLUMN = {"1-0": 0, "1/2-1/2": 1, "0-1": 2}
ENOUGH = 4  # games before a single position says anything


def count(path):
    """{start position: [White wins, draws, Black wins]} of one PGN file."""
    out, tags = {}, {}

    def close():
        if tags.get("FEN") and tags.get("Result") in COLUMN:
            out.setdefault(tags["FEN"], [0, 0, 0])[COLUMN[tags["Result"]]] += 1
        tags.clear()

    with open(path, encoding="utf-8", errors="replace") as f:
        in_tags = False
        for line in f:
            if line.startswith("["):
                if not in_tags:
                    close()
                in_tags = True
                m = TAG.match(line)
                if m:
                    tags[m.group(1)] = m.group(2)
            else:
                in_tags = False
    close()
    return out


def row(fen, wdl):
    n = sum(wdl)
    return {"fen": fen, "name": openings.label(fen), "games": n, "white": wdl[0], "draws": wdl[1], "black": wdl[2]}


def summarize(positions):
    often = [(fen, v) for fen, v in positions.items() if sum(v) >= ENOUGH]
    score = lambda v: (v[0] + v[1] / 2) / sum(v)
    onesided = sorted((x for x in often if abs(score(x[1]) - 0.5) >= 0.25),
                      key=lambda x: (-abs(score(x[1]) - 0.5), -sum(x[1])))[:6]
    drawish = sorted((x for x in often if x[1][1] >= 0.75 * sum(x[1])),
                     key=lambda x: (-x[1][1] / sum(x[1]), -sum(x[1])))[:6]
    families = {}
    for fen, v in positions.items():
        total = families.setdefault(openings.label(fen), [0, 0, 0])
        for i in range(3):
            total[i] += v[i]
    top = sorted(families.items(), key=lambda kv: -sum(kv[1]))[:12]
    return {"positions": len(positions), "often": len(often), "enough": ENOUGH,
            "games": sum(sum(v) for v in positions.values()),
            "onesided": [row(*x) for x in onesided], "drawish": [row(*x) for x in drawish],
            "families": [{"name": k, "games": sum(v), "draw": round(100 * v[1] / sum(v), 1),
                          "white": round(100 * score(v), 1)} for k, v in top]}


class Balance:
    def __init__(self, every=600):
        self.every, self.cache, self.stamps = every, {}, None
        self.result, self.started, self.thread = None, 0, None

    def state(self, folders, now_measuring):
        """The latest figures; new ones are computed aside at most every 10 minutes."""
        due = time.time() - self.started >= self.every and not (self.thread and self.thread.is_alive())
        if due and not now_measuring:
            self.started = time.time()
            self.thread = threading.Thread(target=self.compute, args=(list(folders),), daemon=True)
            self.thread.start()
        return self.result

    def compute(self, folders):
        total, stamps = {}, []
        for folder in folders:
            for pgn in ("games.pgn", "match.pgn"):
                path = os.path.join(folder, pgn)
                try:
                    size = os.path.getsize(path)
                    if path not in self.cache or self.cache[path][0] != size:
                        self.cache[path] = (size, count(path))
                except OSError:
                    continue
                stamps.append((path, size))
                for fen, v in self.cache[path][1].items():
                    into = total.setdefault(fen, [0, 0, 0])
                    for i in range(3):
                        into[i] += v[i]
                break
        if sorted(stamps) != self.stamps and total:
            self.stamps = sorted(stamps)
            self.result = dict(summarize(total), time=time.time())
