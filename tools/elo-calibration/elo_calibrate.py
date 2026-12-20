#!/usr/bin/env python3
"""Elo calibration for SiCE (FR-130, SPEC EXT-46).

Plays SiCE at several UCI_Elo levels against reference engines with a known rating
(for example CCRL 40/15 or CCRL Blitz values from docs/COMPETITORS.md) and reports the
measured performance per level, the deviation from the requested Elo and a linear fit
that tells which UCI_Elo setting gives a wanted playing strength.

The games are played by fastchess or cutechess-cli; this script only builds the command
lines, reads the PGN results and does the arithmetic. Nothing in SiCE is changed.

Example:
    python3 tools/elo-calibration/elo_calibrate.py \
        --sice build/sice \
        --opponent "Laser 1.7=/opt/engines/laser:3337" \
        --opponent "Texel 1.07=/opt/engines/texel:3186" \
        --levels 1200,1600,2000 --games 200 --tc 10+0.1 \
        --openings books/8moves.epd --concurrency 4 --out calibration.md

Each opponent is "name=command:elo". The opponents should be roughly as strong as the
levels being measured; a score near 0 % or 100 % says little about the Elo.
"""

import argparse
import math
import os
import re
import shutil
import subprocess
import sys
import time

RESULT_RE = re.compile(r'^\[(White|Black|Result) "([^"]*)"\]')


def parse_opponent(text):
    """'name=command:elo' -> (name, command, elo)."""
    if "=" not in text or ":" not in text:
        raise argparse.ArgumentTypeError("opponent must be name=command:elo, got " + text)
    name, rest = text.split("=", 1)
    cmd, elo = rest.rsplit(":", 1)
    try:
        elo = float(elo)
    except ValueError:
        raise argparse.ArgumentTypeError("opponent Elo is not a number: " + text)
    if not name.strip() or not cmd.strip():
        raise argparse.ArgumentTypeError("opponent needs a name and a command: " + text)
    return name.strip(), cmd.strip(), elo


def find_runner(choice):
    names = {"fastchess": ["fastchess"], "cutechess": ["cutechess-cli", "cutechess"]}
    order = [choice] if choice != "auto" else ["fastchess", "cutechess"]
    for kind in order:
        for exe in names[kind]:
            path = shutil.which(exe)
            if path:
                return kind, path
    return None, None


def engine_args(kind, name, cmd, options):
    args = ["-engine", "name=" + name, "cmd=" + cmd]
    if os.path.dirname(cmd):
        args.append("dir=" + os.path.dirname(os.path.abspath(cmd)))
    for k, v in options.items():
        args.append("option.%s=%s" % (k, v))
    return args


def build_command(kind, runner, a, level, opp, pgn_path):
    games = max(2, a.games + (a.games % 2))
    sice_opts = {"UCI_LimitStrength": "true", "UCI_Elo": str(level)}
    if a.sice_option:
        for o in a.sice_option:
            k, _, v = o.partition("=")
            sice_opts[k] = v
    cmd = [runner]
    cmd += engine_args(kind, "SiCE-%d" % level, a.sice, sice_opts)
    cmd += engine_args(kind, opp[0], opp[1], {})
    each = ["-each", "tc=" + a.tc]
    if kind == "cutechess":
        each.append("proto=uci")
    if a.threads:
        each.append("option.Threads=%d" % a.threads)
    cmd += each
    cmd += ["-rounds", str(games // 2), "-games", "2", "-repeat", "-concurrency", str(a.concurrency)]
    if a.openings:
        fmt = "pgn" if a.openings.lower().endswith(".pgn") else "epd"
        cmd += ["-openings", "file=" + a.openings, "format=" + fmt, "order=random"]
    if kind == "fastchess":
        cmd += ["-pgnout", "file=" + pgn_path]
    else:
        cmd += ["-pgnout", pgn_path]
    return cmd


def read_results(pgn_path, sice_name):
    """Returns (wins, draws, losses) of sice_name in a PGN file."""
    w = d = l = 0
    white = black = None
    if not os.path.exists(pgn_path):
        return 0, 0, 0
    with open(pgn_path, encoding="utf-8", errors="replace") as f:
        for line in f:
            m = RESULT_RE.match(line)
            if not m:
                continue
            tag, value = m.groups()
            if tag == "White":
                white = value
            elif tag == "Black":
                black = value
            else:
                if value == "1/2-1/2":
                    d += 1
                elif value in ("1-0", "0-1"):
                    sice_white = white == sice_name
                    if (value == "1-0") == sice_white:
                        w += 1
                    else:
                        l += 1
                white = black = None
    return w, d, l


def expected(r, opp):
    return 1.0 / (1.0 + 10.0 ** ((opp - r) / 400.0))


def performance(results):
    """Maximum-likelihood rating against several opponents. results: [(opp_elo, w, d, l)].
    Returns (rating, error95) or (None, None) without decisive information."""
    n = sum(w + d + l for _, w, d, l in results)
    score = sum(w + 0.5 * d for _, w, d, l in results)
    if n == 0:
        return None, None
    # Keep a 0 % or 100 % score finite: half a point is moved to the other side.
    score = min(max(score, 0.5), n - 0.5)
    lo, hi = -1000.0, 5000.0
    for _ in range(100):
        mid = (lo + hi) / 2
        exp = sum((w + d + l) * expected(mid, e) for e, w, d, l in results)
        if exp < score:
            lo = mid
        else:
            hi = mid
    rating = (lo + hi) / 2
    # Error from the variance of the per-game score (trinomial), converted with the slope
    # of the logistic curve at the measured score.
    mean = score / n
    var = sum(w * (1 - mean) ** 2 + d * (0.5 - mean) ** 2 + l * mean ** 2 for _, w, d, l in results) / n
    se = math.sqrt(var / n) if n > 1 else 0.5
    slope = sum((w + d + l) * expected(rating, e) * (1 - expected(rating, e)) for e, w, d, l in results) / n
    slope *= math.log(10) / 400.0
    err = 1.96 * se / slope if slope > 0 else float("inf")
    return rating, err


def linear_fit(points):
    """Least squares measured = a * set + b. Returns (a, b) or None."""
    if len(points) < 2:
        return None
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
    sxx = sum((x - mx) ** 2 for x in xs)
    if sxx == 0:
        return None
    a = sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / sxx
    return a, my - a * mx


def main():
    p = argparse.ArgumentParser(description="Elo calibration of SiCE's UCI_Elo levels (FR-130).")
    p.add_argument("--sice", required=True, help="path to the SiCE program")
    p.add_argument("--opponent", action="append", type=parse_opponent, required=True,
                   help='reference engine as "name=command:elo" (repeatable)')
    p.add_argument("--levels", default="1200,1600,2000", help="UCI_Elo levels, comma separated")
    p.add_argument("--games", type=int, default=200, help="games per level and opponent (even)")
    p.add_argument("--tc", default="10+0.1", help="time control, default 10+0.1")
    p.add_argument("--openings", help="opening file (.epd or .pgn), played with both colours")
    p.add_argument("--concurrency", type=int, default=1, help="games played at the same time")
    p.add_argument("--threads", type=int, default=0, help="set Threads for every engine")
    p.add_argument("--sice-option", action="append", help="extra SiCE option name=value (repeatable)")
    p.add_argument("--runner", choices=["auto", "fastchess", "cutechess"], default="auto")
    p.add_argument("--workdir", default="elo-calibration", help="folder for PGN files and logs")
    p.add_argument("--out", help="write the report as Markdown to this file")
    p.add_argument("--max-deviation", type=float, default=200.0, help="STR-07 tolerance in Elo")
    p.add_argument("--dry-run", action="store_true", help="only print the commands")
    p.add_argument("--reuse", action="store_true", help="skip matches whose PGN file already exists")
    a = p.parse_args()

    try:
        levels = [int(x) for x in a.levels.split(",") if x.strip()]
    except ValueError:
        p.error("--levels must be integers")
    if not levels:
        p.error("no levels given")
    if not a.dry_run and not os.path.isfile(a.sice):
        p.error("SiCE not found: " + a.sice)
    kind, runner = find_runner(a.runner)
    if not runner:
        if a.dry_run:
            kind = "fastchess" if a.runner == "auto" else a.runner
            runner = kind if kind == "fastchess" else "cutechess-cli"
        else:
            p.error("neither fastchess nor cutechess-cli found in PATH")
    os.makedirs(a.workdir, exist_ok=True)

    rows = []
    for level in levels:
        per_opp = []
        for opp in a.opponent:
            safe = re.sub(r"[^A-Za-z0-9_.-]+", "_", opp[0])
            pgn = os.path.join(a.workdir, "sice-%d_vs_%s.pgn" % (level, safe))
            cmd = build_command(kind, runner, a, level, opp, pgn)
            if a.dry_run:
                print(" ".join('"%s"' % c if " " in c else c for c in cmd))
                continue
            if not (a.reuse and os.path.exists(pgn)):
                if os.path.exists(pgn):
                    os.remove(pgn)
                log = os.path.join(a.workdir, "sice-%d_vs_%s.log" % (level, safe))
                print("Level %d vs %s (%d games) ..." % (level, opp[0], a.games), flush=True)
                t0 = time.time()
                with open(log, "w") as lf:
                    rc = subprocess.call(cmd, stdout=lf, stderr=subprocess.STDOUT)
                if rc != 0:
                    print("  runner exit code %d, see %s" % (rc, log))
                print("  done in %.0f s" % (time.time() - t0), flush=True)
            w, d, l = read_results(pgn, "SiCE-%d" % level)
            per_opp.append((opp, w, d, l))
            print("  %s: +%d =%d -%d" % (opp[0], w, d, l), flush=True)
        if a.dry_run:
            continue
        rating, err = performance([(o[2], w, d, l) for o, w, d, l in per_opp])
        rows.append((level, per_opp, rating, err))

    if a.dry_run:
        return 0

    lines = ["# SiCE Elo calibration", ""]
    lines.append("SiCE: `%s`, time control %s, %d games per level and opponent, runner %s." %
                 (a.sice, a.tc, a.games, kind))
    lines.append("Opponents: " + ", ".join("%s (%.0f)" % (o[0], o[2]) for o in a.opponent) + ".")
    lines.append("")
    lines.append("| UCI_Elo | Games | Score | Performance | ±95 %% | Deviation | Within ±%.0f |" % a.max_deviation)
    lines.append("|---:|---:|---:|---:|---:|---:|:---:|")
    points = []
    unclear = False
    for level, per_opp, rating, err in rows:
        n = sum(w + d + l for _, w, d, l in per_opp)
        s = sum(w + 0.5 * d for _, w, d, l in per_opp)
        if rating is None:
            lines.append("| %d | 0 | – | – | – | – | – |" % level)
            continue
        dev = rating - level
        if s == 0 or s == n:
            # 0 % or 100 %: only a bound, not a measurement; left out of the fit.
            bound = "≤" if s == 0 else "≥"
            lines.append("| %d | %d | %.1f %% | %s %.0f | – | – | unclear |" % (level, n, 100.0 * s / n, bound, rating))
            unclear = True
            continue
        points.append((level, rating))
        lines.append("| %d | %d | %.1f %% | %.0f | %.0f | %+.0f | %s |" %
                     (level, n, 100.0 * s / n, rating, err, dev, "yes" if abs(dev) <= a.max_deviation else "no"))
    if unclear:
        lines.append("")
        lines.append("A score of 0 % or 100 % gives only a bound: choose opponents closer to that level.")
    lines.append("")
    lines.append("Per opponent:")
    lines.append("")
    lines.append("| UCI_Elo | Opponent | +W | =D | -L |")
    lines.append("|---:|---|---:|---:|---:|")
    for level, per_opp, _, _ in rows:
        for o, w, d, l in per_opp:
            lines.append("| %d | %s | %d | %d | %d |" % (level, o[0], w, d, l))
    fit = linear_fit(points)
    lines.append("")
    if fit and fit[0] > 0:
        aa, bb = fit
        lines.append("Linear fit: measured = %.3f · UCI_Elo %+.0f." % (aa, bb))
        lines.append("")
        lines.append("| Wanted strength | UCI_Elo setting |")
        lines.append("|---:|---:|")
        lo, hi = min(levels), max(levels)
        for target in range(lo - lo % 100, hi + 101, 200):
            lines.append("| %d | %.0f |" % (target, (target - bb) / aa))
    else:
        lines.append("Linear fit: not possible (needs at least two levels with results and a rising curve).")
    report = "\n".join(lines) + "\n"
    print()
    print(report)
    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            f.write(report)
        print("Report written to " + a.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
