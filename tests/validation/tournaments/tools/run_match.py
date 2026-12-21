#!/usr/bin/env python3
"""The one start script for engine matches in this folder (ME-195).

    python3 tools/run_match.py sice_vs_stockfish --manager fastchess --games 100
    python3 tools/run_match.py sice_vs_arasan --manager fastchess --games 1000 --concurrency 4
    python3 tools/run_match.py sice_vs_stockfish --manager fastchess --opponent-elo 2000 --target-elo 2000 --games 1000
    python3 tools/run_match.py sice_vs_all --manager banksia --games 10

Steps: copy build/sice to engines/sice/, stop if its version differs from CMakeLists.txt,
write a run configuration from config/<manager>/<match>.json with absolute paths, play, and
evaluate the PGN. Every run has its own folder results/<manager>/<match>_<time>/; nothing is
overwritten or deleted. --games counts games per pair of engines (rounded up to even).

Exit code: 0 = done (and target reached), 1 = target missed, 2 = the run is not usable
(wrong version, missing files, missing games, crashes, or too few games for the target).
"""

import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
TAG = re.compile(r'^\[(\w+) "(.*)"\]')
BAD_ENDINGS = ("crash", "disconnect", "stall", "illegal", "abandoned", "unterminated")


def fail(text):
    print("ERROR: " + text, file=sys.stderr)
    sys.exit(2)


def uci_name(path):
    try:
        out = subprocess.run([path], input="uci\nquit\n", capture_output=True, text=True, timeout=15).stdout
    except (OSError, subprocess.TimeoutExpired) as e:
        fail("engine does not answer: %s (%s)" % (path, e))
    m = re.search(r"^id name (.+)$", out, re.M)
    if not m:
        fail("engine sent no 'id name': " + path)
    return m.group(1).strip()


def prepare_sice(sice):
    """Copies the build and returns its name; stops if the version is not the current one."""
    if not os.path.isfile(sice):
        fail("SiCE build not found: %s\n  cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build" % sice)
    with open(os.path.join(ROOT, "CMakeLists.txt"), encoding="utf-8") as f:
        m = re.search(r"project\(SiCE VERSION ([\d.]+)", f.read())
    if not m:
        fail("no SiCE version found in CMakeLists.txt")
    name = uci_name(sice)
    if name != "SiCE " + m.group(1):
        fail("%s is '%s', CMakeLists.txt says %s. Build SiCE first." % (sice, name, m.group(1)))
    target = os.path.join(HERE, "engines", "sice", "sice")
    os.makedirs(os.path.dirname(target), exist_ok=True)
    # Replace the file instead of writing into it: a running match keeps its own copy.
    new = "%s.%d" % (target, os.getpid())
    shutil.copy2(sice, new)
    os.chmod(new, 0o755)
    os.replace(new, target)
    return name


def absolute(path):
    return path if os.path.isabs(path) else os.path.normpath(os.path.join(HERE, path))


def parse_tc(text):
    m = re.fullmatch(r"(\d+(?:\.\d+)?)\+(\d+(?:\.\d+)?)", text)
    if not m:
        fail("--tc must be seconds+increment, for example 10+0.1")
    base, inc = float(m.group(1)), float(m.group(2))
    if base > 600 or inc > 10:
        fail("--tc is in seconds per game: %s would take hours per game" % text)
    return base, inc


def fastchess_command(a, cfg, out):
    base, inc = parse_tc(a.tc)
    for e in cfg["engines"]:
        e["cmd"] = absolute(e["cmd"])
        e["dir"] = out  # files an engine writes stay in the run folder
        e["limit"]["tc"].update(time=round(base * 1000), increment=round(inc * 1000))
        if a.opponent_elo and e["name"] != "SiCE":
            e["options"] += [["UCI_LimitStrength", "true"], ["UCI_Elo", str(a.opponent_elo)]]
    if a.syzygy:
        cfg["tb_adjudication"].update(enabled=True, syzygy_dirs=a.syzygy, max_pieces=6)
    cfg["opening"]["file"] = absolute(cfg["opening"]["file"])
    cfg["pgn"]["file"] = os.path.join(out, "games.pgn")
    cfg["log"]["file"] = os.path.join(out, "fastchess.log")
    cfg.update(rounds=a.games // 2, games=2, concurrency=a.concurrency, stats={},
               seed=time.time_ns() % 2 ** 63, config_name=os.path.join(out, "resume.json"))
    run = os.path.join(out, "config.json")
    return run, [absolute("tools/fastchess/fastchess"), "-config", "file=" + run, "stats=false",
                 "outname=" + os.path.join(out, "resume.json")]


def banksia_command(a, cfg, out):
    if a.opponent_elo:
        fail("--opponent-elo needs fastchess")
    base, inc = parse_tc(a.tc)
    with open(absolute("engines.json"), encoding="utf-8") as f:
        engines = json.load(f)
    for e in engines:
        app = e["app"]
        app["command"] = absolute(app["command"])
        app["working folder"] = os.path.dirname(app["command"])
    with open(os.path.join(out, "engines.json"), "w", encoding="utf-8") as f:
        json.dump(engines, f, indent=2)
    cfg["engine configurations"]["path"] = os.path.join(out, "engines.json")
    cfg["base"].update({"games per pair": a.games, "concurrency": a.concurrency, "resumable": False})
    cfg["time control"].update(mode="standard", moves=0, time=base, increment=inc)
    for book in cfg["openings"]["books"]:
        if book["path"]:
            book["path"] = absolute(book["path"])
    logs = cfg["logs"]
    logs["engine"]["path"] = os.path.join(out, "engine.txt")
    logs["pgn"]["path"] = os.path.join(out, "games.pgn")
    logs["result"]["path"] = os.path.join(out, "results.txt")
    cfg["endgames"]["syzygypath"] = a.syzygy or ""
    cfg["game adjudication"]["tablebase"] = bool(a.syzygy)
    run = os.path.join(out, "config.json")
    return run, [absolute("tools/banksia/banksia"), "-t", run, "-yes"]


def read_games(path):
    games, tags = [], {}
    if os.path.isfile(path):
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                m = TAG.match(line)
                if not m:
                    continue
                if m.group(1) == "Event":
                    tags = {}
                    games.append(tags)
                tags[m.group(1)] = m.group(2)
    return games


def elo(score):
    return 400 * math.log10(score / (1 - score))


def evaluate(w, d, l):
    """(score, difference, low, high) with 95 % bounds. Half a point each way keeps 0 % and 100 % finite."""
    n = w + d + l
    score = (w + d / 2) / n
    p = min(max(score, 0.5 / n), 1 - 0.5 / n)
    var = (w * (1 - score) ** 2 + d * (0.5 - score) ** 2 + l * score ** 2) / n
    err = 1.96 * math.sqrt(max(var, 0.25 / n) / n)
    lo, hi = max(p - err, 0.25 / n), min(p + err, 1 - 0.25 / n)
    return score, elo(p), elo(lo), elo(hi)


def main():
    p = argparse.ArgumentParser(description="Play and evaluate an engine match with SiCE.")
    p.add_argument("match", choices=["sice_vs_stockfish", "sice_vs_arasan", "sice_vs_all"])
    p.add_argument("--manager", choices=["fastchess", "banksia"], required=True, help="tournament manager")
    p.add_argument("--games", type=int, default=100, help="games per pair of engines")
    p.add_argument("--tc", default="10+0.1", help="seconds per game + increment (SPEC: 10+0.1)")
    p.add_argument("--concurrency", type=int, default=1)
    p.add_argument("--opponent-elo", type=int, help="limit the opponents with UCI_LimitStrength/UCI_Elo")
    p.add_argument("--target-elo", type=int, help="SiCE must reach this Elo (needs --opponent-elo)")
    p.add_argument("--min-games", type=int, default=1000, help="games needed for a verdict (SPEC: 1000)")
    p.add_argument("--syzygy", default=os.environ.get("SYZYGY_PATH"), help="tablebases for adjudication")
    p.add_argument("--sice", default=os.path.join(ROOT, "build", "sice"))
    p.add_argument("--dry-run", action="store_true", help="only write the run configuration")
    a = p.parse_args()
    if a.games < 2 or a.concurrency < 1:
        p.error("--games must be at least 2 and --concurrency at least 1")
    if a.target_elo and (not a.opponent_elo or a.match == "sice_vs_all"):
        p.error("--target-elo needs --opponent-elo and a match against one opponent")
    if a.syzygy and not os.path.isdir(a.syzygy):
        fail("tablebase folder not found: " + a.syzygy)
    a.games += a.games % 2
    parse_tc(a.tc)

    source = absolute("config/%s/%s.json" % (a.manager, a.match))
    if not os.path.isfile(source):
        fail("no configuration for this match: " + source)
    with open(source, encoding="utf-8") as f:
        cfg = json.load(f)
    names = [e["name"] for e in cfg["engines"]] if a.manager == "fastchess" else cfg["players"]
    versions = {"SiCE": prepare_sice(a.sice)}
    for n in names:
        if n != "SiCE":
            versions[n] = uci_name(absolute("engines/%s/%s" % (n.lower(), n.lower())))
    tool = absolute("tools/%s/%s" % (a.manager, a.manager))
    if not os.access(tool, os.X_OK):
        fail("%s not found: %s" % (a.manager, tool))

    base = absolute("results/%s/%s_%s" % (a.manager, a.match, time.strftime("%Y%m%d_%H%M%S")))
    out, n = base, 1
    while True:  # two runs may start in the same second
        try:
            os.makedirs(out)
            break
        except FileExistsError:
            n += 1
            out = "%s_%d" % (base, n)
    run, cmd = (fastchess_command if a.manager == "fastchess" else banksia_command)(a, cfg, out)
    with open(run, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)
    pairs = len(names) * (len(names) - 1) // 2
    head = ["Match: %s with %s, %s s, %d games per pair" % (a.match, a.manager, a.tc, a.games)]
    head += ["%s: %s%s" % (n, versions[n], " (UCI_Elo %d)" % a.opponent_elo
                           if a.opponent_elo and n != "SiCE" else "") for n in names]
    print("\n".join(head) + "\nFolder: " + os.path.relpath(out, HERE), flush=True)
    if a.dry_run:
        return 0
    code = subprocess.call(cmd, cwd=out)

    games = read_games(os.path.join(out, "games.pgn"))
    done = [g for g in games if g.get("Result") in ("1-0", "0-1", "1/2-1/2")
            and not any(b in g.get("Termination", "").lower() for b in BAD_ENDINGS)]
    lines, verdict = head + [""], 0
    if code != 0:
        lines.append("%s ended with exit code %d" % (a.manager, code))
        verdict = 2
    if len(done) != pairs * a.games or len(done) != len(games):
        lines.append("NOT USABLE: %d of %d games finished properly, %d ended with an error"
                     % (len(done), pairs * a.games, len(games) - len(done)))
        verdict = 2
    if any("FEN" not in g for g in done):
        lines.append("NOT USABLE: games without a position from the opening set")
        verdict = 2
    lost = sum("time" in g.get("Termination", "").lower() for g in done)
    if lost:
        lines.append("Games decided on time: %d" % lost)
    for opp in names:
        if opp == "SiCE":
            continue
        w = d = l = 0
        for g in done:
            if {g["White"], g["Black"]} != {"SiCE", opp}:
                continue
            if g["Result"] == "1/2-1/2":
                d += 1
            elif (g["Result"] == "1-0") == (g["White"] == "SiCE"):
                w += 1
            else:
                l += 1
        if w + d + l == 0:
            lines.append("SiCE vs %s: no games" % opp)
            continue
        score, diff, lo, hi = evaluate(w, d, l)
        bound = ">= " if score == 1 else "<= " if score == 0 else ""
        lines.append("SiCE vs %s: +%d =%d -%d, %.1f %%, Elo difference %s%+.0f (95 %%: %+.0f to %+.0f)"
                     % (opp, w, d, l, 100 * score, bound, diff, lo, hi))
        if a.target_elo:
            low = a.opponent_elo + lo
            lines.append("On the UCI_Elo scale of %s: %s%.0f, lower bound %.0f, target %d"
                         % (opp, bound, a.opponent_elo + diff, low, a.target_elo))
            if verdict == 0 and w + d + l < a.min_games:
                lines.append("NO VERDICT: %d games played, %d needed" % (w + d + l, a.min_games))
                verdict = 2
            elif verdict == 0:
                verdict = 0 if low >= a.target_elo else 1
                lines.append("PASS" if verdict == 0 else "FAIL: the lower bound is below the target")
    report = "\n".join(lines)
    with open(os.path.join(out, "summary.txt"), "w", encoding="utf-8") as f:
        f.write(report + "\n")
    print("\n" + report)
    return verdict


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError) as e:  # never report an internal error as "target missed"
        fail("%s: %s" % (type(e).__name__, e))
