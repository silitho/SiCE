#!/usr/bin/env python3
"""Creates the opening set for engine matches with SiCE itself (ME-195).

Every position is reached from the start position by random but sound moves: each move is
drawn from SiCE's best lines within a small margin. Only balanced positions are kept, and
no position appears twice. The set therefore contains no third-party data.

    python3 tools/make_openings.py --engine ../../../build/sice --count 500 \
        --out openings/openings_500.epd
"""

import argparse
import random
import re
import subprocess
import sys

LINE = re.compile(r"multipv (\d+) .*?score (cp|mate) (-?\d+)(.*?) pv (\S+)")


class Engine:
    def __init__(self, path):
        self.p = subprocess.Popen([path], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, bufsize=1)
        self.send("uci")
        self.wait("uciok")

    def send(self, text):
        self.p.stdin.write(text + "\n")
        self.p.stdin.flush()

    def wait(self, prefix):
        lines = []
        while True:
            line = self.p.stdout.readline()
            if not line:
                sys.exit("engine ended unexpectedly")
            lines.append(line.rstrip())
            if line.startswith(prefix):
                return lines

    def lines(self, moves, depth, multipv):
        """Best lines as [(centipawns, move)], best first, from the last full iteration."""
        self.send("setoption name MultiPV value %d" % multipv)
        self.send("position startpos" + (" moves " + " ".join(moves) if moves else ""))
        self.send("go depth %d" % depth)
        best = {}
        for line in self.wait("bestmove"):
            m = LINE.search(line)
            if m and m.group(2) == "cp" and "bound" not in m.group(4):
                best[int(m.group(1))] = (int(m.group(3)), m.group(5))
        return [best[k] for k in sorted(best)]

    def fen(self, moves):
        self.send("position startpos moves " + " ".join(moves))
        self.send("d")
        self.send("isready")
        for line in self.wait("readyok"):
            if line.startswith("Fen: "):
                return line[5:]
        sys.exit("engine printed no FEN")


def main():
    p = argparse.ArgumentParser(description="Create a balanced opening set with SiCE.")
    p.add_argument("--engine", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--count", type=int, default=500)
    p.add_argument("--plies", type=int, default=8)
    p.add_argument("--margin", type=int, default=50, help="largest loss per move in centipawns")
    p.add_argument("--balance", type=int, default=50, help="largest final score in centipawns")
    p.add_argument("--seed", type=int, default=195)
    a = p.parse_args()
    rng = random.Random(a.seed)
    engine = Engine(a.engine)
    seen, out = set(), []
    while len(out) < a.count:
        moves = []
        for _ in range(a.plies):
            lines = engine.lines(moves, 7, 8)
            if not lines:
                break
            moves.append(rng.choice([m for cp, m in lines if cp >= lines[0][0] - a.margin]))
        if len(moves) < a.plies:
            continue
        final = engine.lines(moves, 13, 1)
        if not final or abs(final[0][0]) > a.balance:
            continue
        fen = engine.fen(moves)
        key = " ".join(fen.split()[:4])
        if key in seen:
            continue
        seen.add(key)
        out.append(fen)
    engine.send("quit")
    with open(a.out, "w", encoding="ascii") as f:
        f.write("\n".join(out) + "\n")
    print("%d positions written to %s" % (len(out), a.out))


if __name__ == "__main__":
    main()
