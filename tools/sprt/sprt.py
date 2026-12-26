#!/usr/bin/env python3
"""SPRT matches between two SiCE builds (FR-155, SPEC EXT-69).

A sequential probability ratio test plays until the result is clear instead of playing a
fixed number of games. fastchess plays the games and does the statistics; this script writes
its configuration, keeps the match running in the background and reads the result.

    python3 tools/sprt/sprt.py start --new build/sice --base build-old/sice --name lmr
    python3 tools/sprt/sprt.py status            # latest run, or: status sprt/<run>
    python3 tools/sprt/sprt.py stop
    python3 tools/sprt/sprt.py resume

The match runs detached from the terminal and survives closing it. Every run has its own
folder sprt/<name>_<time>/ with copies of both programs, so SiCE can be rebuilt meanwhile.

Exit code of status and of start/resume --wait: 0 = the new build passed (H1), 1 = it did not
(H0), 2 = the run is not usable, 3 = no decision (yet).
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RUNS = os.path.join(ROOT, "sprt")
FASTCHESS = os.path.join(ROOT, "tests", "validation", "tournaments", "tools", "fastchess", "fastchess")

# Bounds in normalized Elo: H0 "the difference is elo0", H1 "the difference is elo1".
TESTS = {"gain": (0.0, 10.0), "small": (0.0, 5.0), "noloss": (-10.0, 0.0)}
BAD_ENDINGS = ("disconnect", "stall", "illegal")

FINISHED = re.compile(r"^Finished game \d+ \((\S+) vs (\S+)\): \S+ \{(.*)\}")
LLR = re.compile(r"^LLR: (\S+) \((\S+)%\)")


def fail(text):
    print("ERROR: " + text, file=sys.stderr)
    sys.exit(2)


def find_fastchess(path):
    path = path or shutil.which("fastchess") or FASTCHESS
    if not os.access(path, os.X_OK):
        fail("fastchess not found (%s); use --fastchess" % path)
    return os.path.abspath(path)


def fast_cores():
    """Number of fast cores; slow cores would distort the time control."""
    try:
        out = subprocess.run(["sysctl", "-n", "hw.perflevel0.physicalcpu"], capture_output=True, text=True)
        return max(1, int(out.stdout))
    except (OSError, ValueError):
        return max(1, (os.cpu_count() or 2) // 2)


def uci_name(path):
    try:
        out = subprocess.run([path, "--no-ini"], input="uci\nquit\n", capture_output=True, text=True, timeout=20).stdout
    except (OSError, subprocess.TimeoutExpired) as e:
        fail("engine does not answer: %s (%s)" % (path, e))
    m = re.search(r"^id name (.+)$", out, re.M)
    if not m:
        fail("engine sent no 'id name': " + path)
    return m.group(1).strip()


def parse_tc(text):
    m = re.fullmatch(r"(\d+(?:\.\d+)?)\+(\d+(?:\.\d+)?)", text)
    if not m or float(m.group(1)) <= 0:
        fail("--tc must be seconds+increment, for example 6+0.06")
    return round(float(m.group(1)) * 1000), round(float(m.group(2)) * 1000)


def parse_options(texts):
    result = []
    for t in texts:
        name, sep, value = t.partition("=")
        if not sep or not name.strip():
            fail("an engine option must be name=value, got " + t)
        result.append([name.strip(), value.strip()])
    return result


def digest(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def revision(program):
    """Commit of the checkout the program was built in, for the link to the tested code; None outside one."""
    def git(*args):
        try:
            p = subprocess.run(["git", "-C", os.path.dirname(os.path.realpath(program)), *args],
                               capture_output=True, text=True, timeout=30)
        except (OSError, subprocess.TimeoutExpired):
            return None
        return p.stdout.strip() if p.returncode == 0 else None
    commit = git("rev-parse", "HEAD")
    return commit and {"commit": commit, "dirty": bool(git("status", "--porcelain", "--untracked-files=no"))}


def write_config(a, out):
    base, inc = parse_tc(a.tc)
    with open(a.openings, encoding="utf-8") as f:
        positions = sum(1 for line in f if line.strip())
    if not positions:
        fail("no positions in " + a.openings)
    engines = []
    for name, extra in (("new", a.new_option), ("base", a.base_option)):
        options = {"Hash": str(a.hash), "Threads": str(a.threads)}
        options.update(parse_options(a.option + extra))
        engines.append({
            "name": name, "dir": out, "cmd": os.path.join(out, "sice-" + name), "args": "--no-ini",
            "restart": False, "options": [[k, v] for k, v in options.items()], "variant": 0,
            "limit": {"tc": {"time": base, "increment": inc, "fixed_time": 0, "moves": 0, "timemargin": 0},
                      "nodes": 0, "plies": 0}})
    adjudicate = not a.no_adjudication
    cfg = {
        "resign": {"enabled": adjudicate, "move_count": 3, "score": 600, "twosided": True},
        "draw": {"enabled": adjudicate, "move_number": 40, "move_count": 8, "score": 10},
        "maxmoves": {"enabled": False, "move_count": 1},
        "tb_adjudication": {"enabled": False, "syzygy_dirs": "", "max_pieces": 0, "ignore_50_move_rule": False},
        "opening": {"file": os.path.abspath(a.openings), "format": 0, "order": 0, "plies": -1, "start": 1},
        "pgn": {"additional_lines_rgx": [], "event_name": "SPRT " + a.name, "site": "?",
                "file": os.path.join(out, "games.pgn"), "notation": 0, "append_file": True,
                "track_nodes": False, "track_seldepth": False, "track_nps": True, "track_hashfull": False,
                "track_tbhits": False, "track_timeleft": False, "track_latency": False, "track_pv": False,
                "min": False, "crc": False},
        "epd": {"file": "", "append_file": True},
        "sprt": {"enabled": True, "alpha": a.alpha, "beta": a.beta, "elo0": a.elo0, "elo1": a.elo1,
                 "model": "normalized"},
        "config_name": os.path.join(out, "state.json"), "output": 0, "seed": time.time_ns() % 2 ** 63,
        "variant": 0, "type": 0, "gauntlet_seeds": 1, "ratinginterval": 10, "scoreinterval": 1, "wait": 0,
        "autosaveinterval": 20, "games": 2, "rounds": a.max_games // 2, "concurrency": a.concurrency,
        "force_concurrency": False, "recover": True, "noswap": False, "reverse": False, "report_penta": True,
        "affinity": False, "check_mate_pvs": False, "show_latency": False,
        # Live boards of the spectator page (tools/watch) need the engine communication: fastchess's
        # level 1 is "trace", 2 is "info". About 1 MB per game.
        "log": {"file": os.path.join(out, "fastchess.log"), "level": 2 if a.no_live else 1, "append_file": True,
                "compress": False, "realtime": True, "engine_coms": not a.no_live},
        "engines": engines, "stats": {}}
    with open(os.path.join(out, "state.json"), "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)
    if a.max_games > 4 * positions:
        print("Note: %d games with only %d positions, each one will be used several times" % (a.max_games, positions))


def run_folder(path):
    if path:
        out = os.path.abspath(path)
    else:
        runs = [os.path.join(RUNS, d) for d in os.listdir(RUNS)] if os.path.isdir(RUNS) else []
        runs = [r for r in runs if os.path.isfile(os.path.join(r, "run.json"))]
        if not runs:
            fail("no run found in " + RUNS)
        out = max(runs, key=lambda r: os.path.getmtime(os.path.join(r, "run.json")))
    if not os.path.isfile(os.path.join(out, "run.json")):
        fail("not a run folder: " + out)
    return out


def load(out, name):
    with open(os.path.join(out, name), encoding="utf-8") as f:
        return json.load(f)


def running_pid(out):
    """Process id of the fastchess of this run, or None. Checks that the id was not reused."""
    try:
        with open(os.path.join(out, "pid"), encoding="ascii") as f:
            pid = int(f.read())
    except (OSError, ValueError):
        return None
    ps = subprocess.run(["ps", "-ww", "-o", "stat=,command=", "-p", str(pid)], capture_output=True, text=True).stdout
    return pid if os.path.join(out, "state.json") in ps and not ps.startswith("Z") else None


def launch(out, wait):
    """Starts fastchess in its own session, so that closing the terminal does not end it."""
    info = load(out, "run.json")
    cmd = [info["fastchess"], "-config", "file=" + os.path.join(out, "state.json"),
           "outname=" + os.path.join(out, "state.json")]
    with open(os.path.join(out, "output.txt"), "ab") as log:
        p = subprocess.Popen(cmd, cwd=out, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT,
                             start_new_session=True)
    with open(os.path.join(out, "pid"), "w", encoding="ascii") as f:
        f.write(str(p.pid))
    if sys.platform == "darwin":  # no idle sleep while the match runs
        subprocess.Popen(["caffeinate", "-i", "-w", str(p.pid)], stdin=subprocess.DEVNULL,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    if wait:
        try:
            p.wait()
        except KeyboardInterrupt:
            os.kill(p.pid, signal.SIGINT)
            p.wait()
        return report(out)
    time.sleep(2)
    if p.poll() not in (None, 0):
        with open(os.path.join(out, "output.txt"), encoding="utf-8", errors="replace") as f:
            fail("fastchess ended at once:\n" + f.read()[-2000:])
    print("Running in the background. Result: python3 tools/sprt/sprt.py status " + os.path.relpath(out))
    return 0


def report(out):
    info, cfg = load(out, "run.json"), load(out, "state.json")
    sprt, running = cfg["sprt"], running_pid(out) is not None
    block, llr, percent, completed = [], None, 0.0, False
    bad, late = {"new": 0, "base": 0}, {"new": 0, "base": 0}
    path = os.path.join(out, "output.txt")
    lines = []
    if os.path.isfile(path):
        with open(path, encoding="utf-8", errors="replace") as f:
            lines = f.read().splitlines()
    for i, line in enumerate(lines):
        m = FINISHED.match(line)
        if m:
            reason = m.group(3).lower()
            side = m.group(1) if reason.startswith("white") else m.group(2)
            if "on time" in reason:
                late[side] = late.get(side, 0) + 1
            elif any(b in reason for b in BAD_ENDINGS):
                bad[side] = bad.get(side, 0) + 1
            continue
        m = LLR.match(line)
        if m:
            llr, percent = m.group(1), float(m.group(2))
            block = [x for x in lines[max(0, i - 5):i] if re.match(r"(Elo|LOS|Games|Ptnml)", x)]
        elif line.startswith("SPRT (") and " completed - " in line:
            completed = True

    text = ["%s: new = %s, base = %s" % (os.path.basename(out), info["new"], info["base"]),
            "%s s, SPRT [%g, %g] normalized Elo, alpha %g, beta %g, at most %d games"
            % (info["tc"], sprt["elo0"], sprt["elo1"], sprt["alpha"], sprt["beta"], 2 * cfg["rounds"])]
    text += block
    if llr is not None:
        text.append("LLR: %s (%.1f %% of the way to %s)" % (llr, abs(percent), "H0" if llr.startswith("-") else "H1"))
    for side in ("new", "base"):
        if late.get(side):
            text.append("Lost on time: %s, %d games" % (side, late[side]))
    # fastchess names H1 also when it only ran out of games, so the ratio itself decides.
    if sum(bad.values()):
        code = 2
        text.append("NOT USABLE: games ended by a crash, a hang or an illegal move: new %d, base %d"
                    % (bad["new"], bad["base"]))
    elif completed and abs(percent) >= 100:
        code = 1 if llr.startswith("-") else 0
        text.append("FAILED: H0 accepted, no sign of %+g Elo" % sprt["elo1"] if code else
                    "PASSED: H1 accepted, better than %+g Elo" % sprt["elo0"])
    else:
        code = 3
        text.append("NO DECISION: " + ("still running" if running else
                    "stopped; continue with resume (--max-games if the limit was reached)"))
    text = "\n".join(text)
    if not running:
        with open(os.path.join(out, "summary.txt"), "w", encoding="utf-8") as f:
            f.write(text + "\n")
    print(text)
    return code


def start(a):
    if a.elo0 is None and a.elo1 is None:
        a.elo0, a.elo1 = TESTS[a.test]
    if a.elo0 is None or a.elo1 is None or a.elo0 >= a.elo1:
        fail("--elo0 and --elo1 belong together, and elo0 must be the smaller one")
    if not (0 < a.alpha < 0.5 and 0 < a.beta < 0.5):
        fail("--alpha and --beta must be between 0 and 0.5")
    if a.max_games < 2 or a.concurrency < 1:
        fail("--max-games must be at least 2 and --concurrency at least 1")
    if not re.fullmatch(r"[\w.-]+", a.name):
        fail("--name may contain letters, digits, '.', '_' and '-' only")
    fastchess = find_fastchess(a.fastchess)
    for path in (a.new, a.base, a.openings):
        if not os.path.isfile(path):
            fail("file not found: " + path)
    names = uci_name(os.path.abspath(a.new)), uci_name(os.path.abspath(a.base))
    if digest(a.new) == digest(a.base) and a.new_option == a.base_option:
        print("Note: both programs are the same file with the same options")
    out = os.path.join(RUNS, "%s_%s" % (a.name, time.strftime("%Y%m%d_%H%M%S")))
    os.makedirs(out)
    for source, name in ((a.new, "new"), (a.base, "base")):
        target = os.path.join(out, "sice-" + name)
        shutil.copy2(source, target)
        os.chmod(target, 0o755)
    write_config(a, out)
    with open(os.path.join(out, "run.json"), "w", encoding="utf-8") as f:
        json.dump({"fastchess": fastchess, "tc": a.tc,
                   "new": " ".join([names[0]] + a.new_option), "base": " ".join([names[1]] + a.base_option),
                   "new_sha256": digest(a.new), "base_sha256": digest(a.base),
                   "new_rev": {"commit": a.new_rev} if a.new_rev else revision(a.new),
                   "base_rev": {"commit": a.base_rev} if a.base_rev else revision(a.base),
                   "title": a.title, "text": a.text}, f, indent=2)
    print("Folder: " + os.path.relpath(out))
    return 0 if a.dry_run else launch(out, a.wait)


def resume(a):
    out = run_folder(a.run)
    if running_pid(out):
        fail("this run is still running")
    if a.max_games or a.concurrency:
        cfg = load(out, "state.json")
        cfg["rounds"] = a.max_games // 2 if a.max_games else cfg["rounds"]
        cfg["concurrency"] = a.concurrency or cfg["concurrency"]
        with open(os.path.join(out, "state.json"), "w", encoding="utf-8") as f:
            json.dump(cfg, f, indent=2)
    print("Folder: " + os.path.relpath(out))
    return launch(out, a.wait)


def stop(a):
    out = run_folder(a.run)
    pid = running_pid(out)
    if not pid:
        fail("this run is not running")
    os.kill(pid, signal.SIGINT)  # fastchess saves the results and ends
    for _ in range(60):
        if not running_pid(out):
            report(out)
            return 0
        time.sleep(0.5)
    fail("fastchess (process %d) did not end within 30 s" % pid)


def main():
    p = argparse.ArgumentParser(description="SPRT matches between two SiCE builds.")
    sub = p.add_subparsers(dest="command", required=True)
    s = sub.add_parser("start", help="start a match in the background")
    s.add_argument("--new", required=True, help="program with the change")
    s.add_argument("--base", required=True, help="program without the change")
    s.add_argument("--name", default="sprt", help="name of the run folder")
    s.add_argument("--test", choices=sorted(TESTS), default="gain",
                   help="gain = [0, 10] (default), small = [0, 5], noloss = [-10, 0]")
    s.add_argument("--elo0", type=float, help="own lower bound (normalized Elo)")
    s.add_argument("--elo1", type=float, help="own upper bound (normalized Elo)")
    s.add_argument("--alpha", type=float, default=0.05, help="risk of accepting a useless change")
    s.add_argument("--beta", type=float, default=0.05, help="risk of rejecting a good change")
    s.add_argument("--tc", default="6+0.06", help="seconds per game + increment")
    s.add_argument("--max-games", type=int, default=20000)
    s.add_argument("--concurrency", type=int, default=fast_cores(), help="default: number of fast cores")
    s.add_argument("--hash", type=int, default=16)
    s.add_argument("--threads", type=int, default=1)
    s.add_argument("--option", action="append", default=[], metavar="NAME=VALUE", help="UCI option for both")
    s.add_argument("--new-option", action="append", default=[], metavar="NAME=VALUE")
    s.add_argument("--base-option", action="append", default=[], metavar="NAME=VALUE")
    s.add_argument("--openings", default=os.path.join(HERE, "openings.epd"), help="EPD file")
    s.add_argument("--no-adjudication", action="store_true", help="play every game to its end")
    s.add_argument("--title", help="name of the test on the spectator page")
    s.add_argument("--text", help="what is tested, for the spectator page")
    s.add_argument("--new-rev", help="commit of --new (default: the checkout it was built in)")
    s.add_argument("--base-rev", help="commit of --base")
    s.add_argument("--no-live", action="store_true", help="do not log the engines for the spectator page")
    s.add_argument("--fastchess", help="default: PATH, then the tournament folder")
    s.add_argument("--wait", action="store_true", help="stay in the foreground until the end")
    s.add_argument("--dry-run", action="store_true", help="only prepare the run folder")
    s.set_defaults(run_command=start)
    r = sub.add_parser("resume", help="continue a stopped match")
    r.add_argument("run", nargs="?", help="run folder (default: the latest)")
    r.add_argument("--max-games", type=int)
    r.add_argument("--concurrency", type=int)
    r.add_argument("--wait", action="store_true")
    r.set_defaults(run_command=resume)
    for name, function, text in (("status", lambda a: report(run_folder(a.run)), "show the result so far"),
                                 ("stop", stop, "stop a match; resume continues it")):
        c = sub.add_parser(name, help=text)
        c.add_argument("run", nargs="?", help="run folder (default: the latest)")
        c.set_defaults(run_command=function)
    a = p.parse_args()
    return a.run_command(a)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError) as e:
        fail("%s: %s" % (type(e).__name__, e))
