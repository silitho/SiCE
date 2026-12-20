#!/usr/bin/env python3
"""SPSA tuning of SiCE's search constants (FR-109).

Needs an engine built with `-DSICE_TUNE=ON`, which lists the constants as UCI options.

Plays short games between two copies of the engine whose tunable constants are shifted in
opposite random directions, and moves the constants towards the better side (simultaneous
perturbation stochastic approximation, as in OpenBench). Needs python-chess
(`pip install chess`).

    python3 tools/spsa/spsa.py --engine build/sice --iterations 2000 --pairs 4 \\
        --tc 5+0.05 --concurrency 4 --state spsa_state.json

The constants and their ranges come from the engine's `tune` command. The state file is
written after every iteration; running the script again with the same file continues the run.
The result is printed as `setoption` lines and can be put into a profile or a GUI.
"""
import argparse
import concurrent.futures as cf
import json
import os
import random
import subprocess
import sys
import time

try:
    import chess
    import chess.engine
except ImportError:
    sys.exit("spsa.py needs python-chess: pip install chess")

OPENINGS = [
    "e2e4 e7e5 g1f3 b8c6", "e2e4 c7c5 g1f3 d7d6", "d2d4 d7d5 c2c4 e7e6", "d2d4 g8f6 c2c4 g7g6",
    "c2c4 e7e5 b1c3 g8f6", "e2e4 e7e6 d2d4 d7d5", "e2e4 c7c6 d2d4 d7d5", "g1f3 d7d5 g2g3 g8f6",
    "d2d4 g8f6 c2c4 e7e6 g1f3 b7b6", "e2e4 e7e5 g1f3 g8f6", "d2d4 d7d5 c2c4 c7c6", "e2e4 d7d5 e4d5 d8d5",
]


def read_params(engine, names):
    out = subprocess.run([engine, "tune"], capture_output=True, text=True, check=True).stdout
    params = {}
    for line in out.splitlines():
        parts = [p.strip() for p in line.split(",")]
        if len(parts) != 7 or parts[1] != "int":
            continue
        name = parts[0]
        if names and name not in names:
            continue
        value, lo, hi, c_end, r_end = (float(x) for x in parts[2:])
        params[name] = {"value": value, "min": lo, "max": hi, "c_end": c_end, "r_end": r_end}
    if not params:
        sys.exit("no tunable constants found (engine command 'tune')")
    uci = subprocess.run([engine], input="uci\nquit\n", capture_output=True, text=True).stdout
    missing = [n for n in params if f"option name {n} type" not in uci]
    if missing:
        sys.exit("the engine does not list the tunable constants as UCI options; "
                 "build it with: cmake -DSICE_TUNE=ON ...")
    return params


def play_game(engine, opts_white, opts_black, opening, base, inc, hash_mb):
    """Returns the result from White's view: 1, 0.5 or 0."""
    engines = []
    try:
        for opts in (opts_white, opts_black):
            e = chess.engine.SimpleEngine.popen_uci(engine)
            e.configure(dict(opts, Hash=hash_mb, Threads=1))
            engines.append(e)
        board = chess.Board()
        for m in opening.split():
            board.push_uci(m)
        clock = [base, base]
        while not board.is_game_over(claim_draw=True) and board.fullmove_number < 250:
            side = 0 if board.turn == chess.WHITE else 1
            limit = chess.engine.Limit(white_clock=clock[0], black_clock=clock[1], white_inc=inc, black_inc=inc)
            t0 = time.monotonic()
            result = engines[side].play(board, limit, info=chess.engine.INFO_NONE)
            clock[side] -= time.monotonic() - t0
            if clock[side] < 0 or result.move is None or result.move not in board.legal_moves:
                return 0.0 if side == 0 else 1.0  # time loss or illegal move
            board.push(result.move)
            clock[side] += inc
        outcome = board.outcome(claim_draw=True)
        if outcome is None or outcome.winner is None:
            return 0.5
        return 1.0 if outcome.winner == chess.WHITE else 0.0
    finally:
        for e in engines:
            try:
                e.quit()
            except Exception:
                pass


def main():
    ap = argparse.ArgumentParser(description="SPSA tuning of SiCE's search constants")
    ap.add_argument("--engine", required=True)
    ap.add_argument("--iterations", type=int, default=1000)
    ap.add_argument("--pairs", type=int, default=2, help="game pairs per iteration")
    ap.add_argument("--tc", default="5+0.05", help="base+increment in seconds")
    ap.add_argument("--concurrency", type=int, default=max(1, (os.cpu_count() or 2) - 1))
    ap.add_argument("--hash", type=int, default=16)
    ap.add_argument("--params", default="", help="comma-separated subset (default: all)")
    ap.add_argument("--state", default="spsa_state.json")
    ap.add_argument("--alpha", type=float, default=0.602)
    ap.add_argument("--gamma", type=float, default=0.101)
    ap.add_argument("--A-ratio", type=float, default=0.1, dest="a_ratio")
    args = ap.parse_args()

    base, inc = (float(x) for x in args.tc.split("+")) if "+" in args.tc else (float(args.tc), 0.0)
    names = [n.strip() for n in args.params.split(",") if n.strip()]
    if os.path.exists(args.state):
        with open(args.state) as f:
            state = json.load(f)
    else:
        state = {"iteration": 0, "params": read_params(args.engine, names)}
    params = state["params"]
    N = args.iterations
    A = args.a_ratio * N

    while state["iteration"] < N:
        k = state["iteration"]
        plus, minus, deltas = {}, {}, {}
        for name, p in params.items():
            c = p["c_end"] * N ** args.gamma
            a = p["r_end"] * p["c_end"] ** 2 * (A + N) ** args.alpha
            p["c_k"] = c / (k + 1) ** args.gamma
            p["a_k"] = a / (A + k + 1) ** args.alpha
            d = random.choice((-1, 1))
            deltas[name] = d
            plus[name] = int(round(min(p["max"], max(p["min"], p["value"] + p["c_k"] * d))))
            minus[name] = int(round(min(p["max"], max(p["min"], p["value"] - p["c_k"] * d))))
        jobs = []
        with cf.ThreadPoolExecutor(args.concurrency) as ex:
            for g in range(args.pairs):
                opening = random.choice(OPENINGS)
                jobs.append((1, ex.submit(play_game, args.engine, plus, minus, opening, base, inc, args.hash)))
                jobs.append((-1, ex.submit(play_game, args.engine, minus, plus, opening, base, inc, args.hash)))
            score = 0.0  # wins - losses of the "plus" engine
            for sign, job in jobs:
                r = job.result()
                score += (r - 0.5) * 2 * sign
        for name, p in params.items():
            p["value"] = min(p["max"], max(p["min"], p["value"] + p["a_k"] * score / (p["c_k"] * deltas[name])))
        state["iteration"] = k + 1
        with open(args.state + ".tmp", "w") as f:
            json.dump(state, f, indent=1)
        os.replace(args.state + ".tmp", args.state)
        print(f"iteration {k + 1}/{N}: score {score:+.0f}  " +
              " ".join(f"{n}={p['value']:.1f}" for n, p in params.items()), flush=True)

    print("\nResult:")
    for n, p in params.items():
        print(f"setoption name {n} value {int(round(p['value']))}")


if __name__ == "__main__":
    main()
