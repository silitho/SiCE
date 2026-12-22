"""Live connection to a UCI engine for checks that need timing or an ongoing search."""
import os
import queue
import re
import subprocess
import threading
import time


def check(text, cond, detail=""):
    print(("PASS " if cond else "FAIL ") + text + (f" ({detail})" if detail != "" else ""), flush=True)
    return bool(cond)


def skip(text):
    print("SKIP " + text, flush=True)


class Engine:
    def __init__(self, options=None, args=(), std=True, cwd=None):
        self.p = subprocess.Popen([os.environ["SICE_ENGINE"], "--no-ini", *args], cwd=cwd, text=True, bufsize=1,
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        self.q = queue.Queue()
        self.log = []
        threading.Thread(target=self._read, daemon=True).start()
        if std:
            self.send("uci")
            self.wait("uciok")
            opts = {"Threads": 1, "Hash": 16, "RandomSeed": 1}
            opts.update(options or {})
            for k, v in opts.items():
                self.option(k, v)
            self.send("ucinewgame")
            self.ready()

    def _read(self):
        for line in self.p.stdout:
            self.q.put((time.perf_counter(), line.rstrip("\n")))
        self.q.put((time.perf_counter(), None))

    def send(self, line):
        self.p.stdin.write(line + "\n")
        self.p.stdin.flush()
        return time.perf_counter()

    def option(self, name, value):
        self.send(f"setoption name {name} value {value}")

    def wait(self, pattern, timeout=30.0):
        """Returns (time, line, lines before) of the first line matching; line is None after the timeout."""
        end = time.perf_counter() + timeout
        seen = []
        while True:
            left = end - time.perf_counter()
            try:
                t, line = self.q.get(timeout=max(left, 0.0001))
            except queue.Empty:
                return None, None, seen
            if line is None:
                return None, None, seen
            self.log.append(line)
            if re.search(pattern, line):
                return t, line, seen
            seen.append(line)

    def ready(self, timeout=10.0):
        self.send("isready")
        return self.wait("^readyok", timeout)[1] is not None

    def go(self, position, go, timeout=30.0):
        """Returns (ms until bestmove, move, lines)."""
        self.ready()
        self.send("position " + position)
        t0 = self.send("go " + go)
        t, line, seen = self.wait("^bestmove", timeout)
        if line is None:
            return None, None, seen
        return (t - t0) * 1000.0, line.split()[1], seen

    def quit(self):
        try:
            self.send("quit")
            return self.p.wait(5)
        except Exception:
            self.p.kill()
            return None


def value(line, key):
    f = line.split()
    return f[f.index(key) + 1] if key in f else None


def infos(lines):
    return [l for l in lines if l.startswith("info depth") and " pv " in l]


B1 = "fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1"
B2 = "fen 8/8/8/8/8/5k2/q7/7K w - - 0 1"


def wac(n):
    """The first n positions of tests/data/wac.epd as FEN."""
    path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "wac.epd")
    return [" ".join(l.split()[:4]) + " 0 1" for l in open(path) if l.strip()][:n]


def mirror(fen):
    """The same position with colours swapped and the board turned upside down."""
    b, stm, castle, ep, half, full = fen.split()
    b = "/".join(r.swapcase() for r in reversed(b.split("/")))
    castle = "".join(sorted(castle.swapcase())) if castle != "-" else "-"
    ep = ep if ep == "-" else ep[0] + {"3": "6", "6": "3"}[ep[1]]
    return " ".join((b, "b" if stm == "w" else "w", castle, ep, half, full))


def evaluate(e, fen=None):
    """Runs eval and returns {term: (mg, eg, blended)} with "white" and "stm" for the totals."""
    if fen:
        e.send("position fen " + fen)
    e.send("eval")
    _, last, lines = e.wait(r"^Eval \(side to move\): ", 10)
    terms = {}
    for l in lines + [last or ""]:
        m = re.match(r"^(\S.*?)\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)$", l)
        if m:
            terms[m.group(1)] = tuple(int(x) for x in m.groups()[1:])
        elif l.startswith("Eval (White): "):
            terms["white"] = int(l.split(": ")[1])
        elif l.startswith("Eval (side to move): "):
            terms["stm"] = int(l.split(": ")[1])
        elif l.startswith("Draw scale: "):
            terms["scale"] = l.split(": ")[1]
        elif l.startswith("Piece values"):
            terms["values"] = l
    return terms
