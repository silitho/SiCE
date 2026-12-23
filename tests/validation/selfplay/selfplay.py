#!/usr/bin/env python3
"""Self-play with and without a feature, as the SPEC asks for in EXT-26, 29-31, 33-39, 47, 60 and 94.

Builds SiCE twice, once as it is and once with the compile switches of the feature turned off, and lets both
play with fastchess. The working tree is not changed: the variants are built from a copy below build/checks.

    selfplay.py EXT-29 EXT-30        only these
    selfplay.py --list               all known features
    selfplay.py                      all features

The games are played in blocks of 30 (300 with fixed nodes). Finished blocks are kept in the folder --out, so an interrupted run
continues where it stopped when it is started again. For a new version use a new or empty folder.

Verdict: "not worse" fails only if the result is significantly worse, i.e. the upper end of the 95 % range is
below 0. With 300 games the range is about +/- 28 Elo, so a small loss would not be noticed.
Exit code: 0 = all passed, 1 = one failed, 2 = a match is not usable.
"""
import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys

TESTS = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ROOT = os.path.dirname(TESTS)
SOURCES = ["CMakeLists.txt", "src", "include", "external", "profiles", "tools"]
FEATURES = {
    "EXT-26": ["CounterMoves", "ContinuationHistory", "CaptureHistory"],
    "EXT-29": ["SingularExtension"],
    "EXT-30": ["ProbCut"],
    "EXT-31": ["InternalIterativeReduction"],
    "EXT-33": ["CorrectionHistory"],
    "EXT-34": ["Threats"],
    "EXT-35": ["PieceTerms"],
    "EXT-36": ["DrawScaling"],
    "EXT-37": ["UpcomingRepetition"],
    "EXT-38": ["Complexity"],
    "EXT-39": ["BulletCorrection"],
    "EXT-47": ["SafeChecks"],
    # the three techniques that 0.3.22 added to 0.3.21
    "EXT-60": ["DoubleExtension", "FallingEvalTime", "DynamicContempt"],
    "EXT-94": ["RookEndgames"],
}
# other conditions than 300 games with 6 s + 0.06 s from the usual openings: (nodes per move, openings, games), from the SPEC
FIXED_NODES = {"EXT-94": (4000, os.path.join("tools", "sprt", "rook_endgames.epd"), 2158)}
TIME_LOSSES = {"EXT-39"}    # the SPEC compares losses on time at 1 s + 0.01 s


def run(cmd, **kw):
    r = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, **kw)
    if r.returncode:
        sys.exit(f"{' '.join(cmd)} ended with code {r.returncode}\n{r.stdout[-2000:]}")
    return r.stdout


def build(name, switches, jobs):
    """Builds a copy of the sources with the switches off, returns the program."""
    top = os.path.join(ROOT, "build", "checks", "selfplay", name)
    src = os.path.join(top, "source")
    shutil.rmtree(src, ignore_errors=True)
    os.makedirs(src)
    for s in SOURCES:
        a, b = os.path.join(ROOT, s), os.path.join(src, s)
        shutil.copytree(a, b) if os.path.isdir(a) else shutil.copy2(a, b)
    for sw in switches:
        found = 0
        for f in os.listdir(os.path.join(src, "src")):
            p = os.path.join(src, "src", f)
            text = open(p, encoding="utf-8").read()
            new, n = re.subn(rf"(constexpr bool {sw} = )true;", r"\1false;", text)
            if n:
                open(p, "w", encoding="utf-8").write(new)
                found += n
        if found != 1:
            sys.exit(f"{name}: switch {sw} found {found} times instead of once")
    out = os.path.join(top, "build")
    run(["cmake", "-S", src, "-B", out, "-DCMAKE_BUILD_TYPE=Release"])
    run(["cmake", "--build", out, "--parallel", str(jobs), "--target", "sice"])
    return os.path.join(out, "sice")


def bench(program):
    return re.search(r"^Nodes: (\d+)", run([program, "--no-ini", "bench"]), re.M)[1]


def elo(score):
    return -400 * math.log10(1 / score - 1) if 0 < score < 1 else math.copysign(math.inf, score - 0.5)


BLOCK = 30


def evaluate(pgns):
    """Result from the view of "with": wins, draws, losses, Elo with the 95 % range from game pairs, losses on time."""
    points, time_loss = [], {"with": 0, "without": 0}
    w = d = l = 0
    pairs = {}
    games = [(i, g) for i, p in enumerate(pgns) for g in open(p, encoding="utf-8", errors="replace").read().split("[Event ")[1:]]
    for i, g in games:
        t = dict(re.findall(r'^\[(\w+) "(.*)"\]', "[Event " + g, re.M))
        if t.get("Result") not in ("1-0", "0-1", "1/2-1/2"):
            continue
        white = t["White"] == "with"
        p = 0.5 if t["Result"] == "1/2-1/2" else float((t["Result"] == "1-0") == white)
        w, d, l = w + (p == 1), d + (p == 0.5), l + (p == 0)
        if "time" in t.get("Termination", "").lower():
            time_loss["with" if p == 0 else "without"] += 1
        pairs.setdefault((i, t["Round"].split(".")[0]), []).append(p)
    points = [sum(x) / 2 for x in pairs.values() if len(x) == 2]
    n = w + d + l
    if len(points) < 2:
        return dict(games=n)
    mean = sum(points) / len(points)
    err = 1.96 * math.sqrt(sum((x - mean) ** 2 for x in points) / (len(points) - 1) / len(points))
    return dict(games=n, pairs=len(points), wins=w, draws=d, losses=l, elo=round(elo(mean), 1),
                low=round(elo(max(mean - err, 1e-6)), 1), high=round(elo(min(mean + err, 1 - 1e-6)), 1), time_losses=time_loss)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("features", nargs="*", metavar="EXT-nn")
    ap.add_argument("--games", type=int, help="default 300, EXT-94 2158")
    ap.add_argument("--concurrency", type=int, default=1)
    ap.add_argument("--fastchess", default=shutil.which("fastchess") or os.path.join(TESTS, "validation/tournaments/tools/fastchess/fastchess"))
    ap.add_argument("--out", default=os.path.join(ROOT, "build", "checks", "selfplay", "results"), help="folder for games and results")
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args()
    if (a.games or 0) % 2:
        ap.error("--games must be even")
    if a.list:
        for k, v in FEATURES.items():
            print(k, " ".join(v))
        return 0
    if not os.access(a.fastchess, os.X_OK):
        sys.exit("fastchess not found, use --fastchess or put it into PATH")
    os.makedirs(a.out, exist_ok=True)
    code, full = 0, None
    for f in a.features or FEATURES:
        if f not in FEATURES:
            sys.exit(f"unknown feature {f}, see --list")
        nodes, book, games = FIXED_NODES.get(f, (0, os.path.join("tests", "validation", "tournaments", "openings", "openings_500.epd"), 300))
        games, book = a.games or games, os.path.join(ROOT, book)
        result = os.path.join(a.out, f + ".json")
        if os.path.exists(result) and json.load(open(result)).get("games") == games:
            r = json.load(open(result))
        else:
            full = full or build("full", [], os.cpu_count())
            off = build(f, FEATURES[f], os.cpu_count())
            tc = f"{nodes} nodes" if nodes else "1+0.01" if f in TIME_LOSSES else "6+0.06"
            block = 300 if nodes else BLOCK
            parts = []
            for first in range(0, games, block):
                n = min(block, games - first)
                pgn = os.path.join(a.out, f"{f}.{first + 1:04d}.pgn")
                parts.append(pgn)
                if os.path.exists(pgn):
                    if evaluate([pgn])["games"] == n:
                        continue
                    os.remove(pgn)
                cmd = [a.fastchess, "-engine", "cmd=" + full, "name=with", "args=--no-ini", "-engine", "cmd=" + off, "name=without", "args=--no-ini",
                       "-each", "proto=uci", f"nodes={nodes}" if nodes else "tc=" + tc, "option.Hash=16", "option.Threads=1",
                       "-openings", "file=" + book, "format=epd", "order=sequential", f"start={first // 2 + 1}",
                       "-rounds", str(n // 2), "-games", "2", "-repeat", "-concurrency", str(a.concurrency), "-pgnout", "file=" + pgn, "-recover"]
                with open(os.path.join(a.out, f + ".log"), "a") as log:
                    log.write(run(cmd, cwd=a.out))
            r = dict(feature=f, switches=FEATURES[f], tc=tc, bench_with=bench(full), bench_without=bench(off), **evaluate(parts))
            json.dump(r, open(result, "w"), indent=1)
        head = f"{f}  without {', '.join(FEATURES[f])}: {r['games']} games"
        if r["games"] < games or "elo" not in r:
            print(f"NOT USABLE  {head}"); code = 2; continue
        t = r["time_losses"]
        good = t["with"] <= t["without"] if f in TIME_LOSSES else r["high"] >= 0
        print(f"{'PASS' if good else 'FAIL'}  {head}, +{r['wins']} ={r['draws']} -{r['losses']}, {r['tc']}, Elo {r['elo']:+} (95 %: {r['low']:+} to {r['high']:+}), "
              f"lost on time: with {t['with']}, without {t['without']}", flush=True)
        if not good:
            code = max(code, 1)
    return code


if __name__ == "__main__":
    sys.exit(main())
