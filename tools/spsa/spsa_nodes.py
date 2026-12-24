#!/usr/bin/env python3
"""SPSA tuning of SiCE's search constants with a fixed node count per move (FR-109).

Like spsa.py, but the games are played by fastchess without a clock, so other load on the
computer does not distort the result. Every worker plays its own batch of game pairs with its
own random shift and applies the result as soon as the batch is done. Only the Python standard
library is needed. The engine must be built with -DSICE_TUNE=ON.

    python3 tools/spsa/spsa_nodes.py --engine build-tune/sice --fastchess fastchess \\
        --openings tools/sprt/openings.epd --nodes 25000 --pairs 30000 --workers 4 --state s.json

Run it again with the same state file to continue. To stop it, create the file <state>.stop.
"""
import argparse
import json
import os
import random
import re
import subprocess
import sys
import threading
import time

ap = argparse.ArgumentParser()
ap.add_argument("--engine", required=True)
ap.add_argument("--fastchess", required=True)
ap.add_argument("--openings", required=True)
ap.add_argument("--nodes", type=int, default=25000)
ap.add_argument("--pairs", type=int, default=30000, help="game pairs in total")
ap.add_argument("--batch", type=int, default=8, help="game pairs per update")
ap.add_argument("--workers", type=int, default=4)
ap.add_argument("--skip", default="", help="comma-separated constants to leave alone")
ap.add_argument("--r-end", type=float, default=0.003)
ap.add_argument("--state", default="spsa_state.json")
a = ap.parse_args()
ALPHA, GAMMA = 0.602, 0.101
N, A = a.pairs, 0.1 * a.pairs
engine = os.path.abspath(a.engine)

if os.path.exists(a.state):
    st = json.load(open(a.state))
else:
    st = {"done": 0, "score": 0, "params": {}, "trace": []}
    skip = set(filter(None, a.skip.split(",")))
    uci = subprocess.run([engine, "--no-ini"], input="uci\nquit\n", capture_output=True, text=True).stdout
    for line in subprocess.run([engine, "tune"], capture_output=True, text=True, check=True).stdout.splitlines():
        p = [x.strip() for x in line.split(",")]
        if len(p) != 7 or p[0] in skip:
            continue
        if f"option name {p[0]} type" not in uci:
            sys.exit(f"{p[0]} is not a UCI option, build with -DSICE_TUNE=ON")
        v, lo, hi, c = map(float, p[2:6])
        st["params"][p[0]] = {"start": v, "value": v, "min": lo, "max": hi, "c": c}
lock = threading.Lock()
failed = threading.Event()


def play(plus, minus):
    def eng(name, o):
        return ["-engine", f"cmd={engine}", f"name={name}", "args=--no-ini"] + [f"option.{k}={v}" for k, v in o.items()]
    cmd = ([a.fastchess] + eng("plus", plus) + eng("minus", minus) +
           ["-each", "tc=inf", f"nodes={a.nodes}", "option.Hash=16", "option.Threads=1",
            "option.Bitbases=false",  # their background thread would use another core and make games irreproducible
            "-openings", f"file={a.openings}", "format=epd", "order=random", "-srand", str(random.randrange(1, 2**31)),
            "-rounds", str(a.batch), "-repeat", "-concurrency", "1",
            "-resign", "movecount=3", "score=600", "-draw", "movenumber=40", "movecount=8", "score=10"])
    out = subprocess.run(cmd, capture_output=True, text=True)
    text = out.stdout + out.stderr
    m = re.findall(r"Games: (\d+), Wins: (\d+), Losses: (\d+)", text)
    if not m or int(m[-1][0]) != 2 * a.batch or re.search(r"illegal|disconnect|stall|crash|not an option|unknown option", text, re.I):
        raise RuntimeError(text[-3000:])
    return int(m[-1][1]) - int(m[-1][2])


def worker():
    while not failed.is_set() and not os.path.exists(a.state + ".stop"):
        with lock:
            k = st["done"]
            if k >= N:
                return
            d, ck, plus, minus = {}, {}, {}, {}
            for n, p in st["params"].items():
                ck[n] = p["c"] * (N / (k + 1)) ** GAMMA
                d[n] = random.choice((-1, 1))
                # random rounding, so that a shift below one unit still has an effect on average
                for side, sign in ((plus, 1), (minus, -1)):
                    x = p["value"] + sign * ck[n] * d[n]
                    side[n] = int(min(p["max"], max(p["min"], int(x // 1) + (random.random() < x % 1))))
        try:
            s = play(plus, minus)
        except Exception as e:
            failed.set()
            print("FAILED:", e, flush=True)
            return
        with lock:
            for n, p in st["params"].items():
                step = a.r_end * p["c"] ** 2 * ((A + N) / (A + k + 1)) ** ALPHA / ck[n]
                p["value"] = min(p["max"], max(p["min"], p["value"] + step * s * d[n]))
            st["done"] += a.batch
            st["score"] += s
            if st["done"] // 1000 != (st["done"] - a.batch) // 1000:
                st["trace"].append([st["done"]] + [round(p["value"], 2) for p in st["params"].values()])
                print(time.strftime("%H:%M"), st["done"], " ".join(f"{n}={p['value']:.1f}" for n, p in st["params"].items()), flush=True)
            json.dump(st, open(a.state + ".tmp", "w"), indent=1)
            os.replace(a.state + ".tmp", a.state)


ts = [threading.Thread(target=worker) for _ in range(a.workers)]
[t.start() for t in ts]
[t.join() for t in ts]
if failed.is_set():
    sys.exit(1)
print("DONE" if st["done"] >= N else "STOPPED", st["done"])
for n, p in st["params"].items():
    print(f"setoption name {n} value {round(p['value'])}  (was {p['start']:.0f})")
