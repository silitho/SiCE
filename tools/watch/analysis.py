"""Figures computed from finished games. Only what the files hold; nothing is estimated beyond the rate."""

import math
import re
import time

POINTS = {"1-0": 1.0, "0-1": 0.0, "1/2-1/2": 0.5}
LENGTHS = ((0, 30), (31, 50), (51, 70), (71, 90), (91, 120), (121, None))


def elo(score):
    score = min(max(score, 1e-6), 1 - 1e-6)
    return -400 * math.log10(1 / score - 1)


def stamp(text):
    """"2026-12-26T05:34:58 +0100" (PGN tag of fastchess) as seconds; the zone is this machine's."""
    try:
        return time.mktime(time.strptime(text[:19], "%Y-%m-%dT%H:%M:%S"))
    except (TypeError, ValueError):
        return None


def ply_count(text):
    text = re.sub(r"\{[^}]*\}", " ", text)
    return sum(1 for t in text.split() if t[0] not in "0123456789*" or re.match(r"\d+\.+[^\d.]", t))


class Tally:
    """Everything about one match, fed game by game so that a refresh only reads the new ones."""

    def __init__(self, first):
        self.first, self.count = first, 0
        self.wdl = [0, 0, 0]
        self.color = {"white": [0, 0, 0], "black": [0, 0, 0]}
        self.open_pairs, self.penta = {}, [0] * 5
        self.sum = self.squares = 0.0
        self.pairs = 0
        self.openings, self.lengths = {}, []
        self.ends, self.first_start, self.last_end = [], None, None
        self.curve = []

    def add(self, game):
        tags = game["tags"]
        self.count += 1
        result = tags.get("Result")
        if result not in POINTS:
            return
        white = tags.get("Black") != self.first
        points = POINTS[result] if white else 1 - POINTS[result]
        kind = 0 if points == 1 else 1 if points == 0.5 else 2
        self.wdl[kind] += 1
        self.color["white" if white else "black"][kind] += 1
        other = self.open_pairs.pop(tags.get("Round"), None)
        if other is None:
            self.open_pairs[tags.get("Round")] = points
        else:
            score = (points + other) / 2
            self.penta[int(round(score * 4))] += 1
            self.pairs += 1
            self.sum += score
            self.squares += score * score
            if self.pairs % 5 == 0:
                e, error = self.elo()
                if e is not None:
                    self.curve.append([sum(self.wdl), e, error])
        name = tags.get("Opening")
        if name:
            entry = self.openings.setdefault(name.split(":")[0], [0, 0.0])
            entry[0] += 1
            entry[1] += points
        self.lengths.append((game["plies"] + 1) // 2)
        end = stamp(tags.get("GameEndTime"))
        if end:
            start = stamp(tags.get("GameStartTime"))
            self.first_start = self.first_start or start
            self.last_end = end
            self.ends = (self.ends + [end])[-200:]

    def spread(self):
        mean = self.sum / self.pairs
        return mean, max(0.0, self.squares / self.pairs - mean * mean) / self.pairs

    def elo(self):
        """Elo and its 95 % range from game pairs, like fastchess."""
        if self.pairs < 2:
            return None, None
        mean, variance = self.spread()
        if not 0 < mean < 1:
            return None, None
        error = 1.959964 * math.sqrt(variance)
        return round(elo(mean), 1), round((elo(mean + error) - elo(mean - error)) / 2, 1)

    def statistics(self):
        n = sum(self.wdl)
        out = {"games": n, "wins": self.wdl[0], "draws": self.wdl[1], "losses": self.wdl[2],
               "penta": self.penta, "pairs": self.pairs,
               "draw_ratio": round(100 * self.wdl[1] / n, 1) if n else None}
        e, error = self.elo()
        if e is not None:
            out["elo"], out["error"] = e, error
        if self.pairs > 1:
            mean, variance = self.spread()
            if variance > 0:
                out["los"] = round(50 * (1 + math.erf((mean - 0.5) / math.sqrt(2 * variance))), 1)
        return out

    def breakdown(self):
        openings = sorted(self.openings.items(), key=lambda kv: -kv[1][0])[:8]
        bins = [["%d–%d" % (a, b) if b else "ab %d" % a,
                 sum(1 for x in self.lengths if x >= a and (b is None or x <= b))] for a, b in LENGTHS]
        n = len(self.lengths)
        return {"engine": self.first,
                "color": self.color,
                "openings": [{"name": k, "games": v[0], "score": round(100 * v[1] / v[0], 1)} for k, v in openings]
                or None,
                "openings_total": len(self.openings),
                "length": {"mean": round(sum(self.lengths) / n, 1), "min": min(self.lengths),
                           "max": max(self.lengths), "bins": bins} if n else None}


def thin(points, limit=160):
    if len(points) <= limit:
        return points
    step = len(points) / limit
    return [points[int(i * step)] for i in range(limit)] + [points[-1]]


def problem(reason):
    """(kind, side) of a game that ended badly, from fastchess's reason; side "white" or "black"."""
    text = reason.lower()
    side = "white" if text.startswith("white") else "black"
    for kind, words in (("time", ("on time",)), ("crash", ("disconnect", "crash")), ("stall", ("stall",)),
                        ("illegal", ("illegal",))):
        if any(w in text for w in words):
            return kind, side
    return None
