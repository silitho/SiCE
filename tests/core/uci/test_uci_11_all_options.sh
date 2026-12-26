#!/bin/bash
# UCI-10, UCI-11, ERR-04, OPT-02, ARG-07: the rules for setoption hold for every option that uci reports
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "UCI-10, UCI-11, ERR-04, OPT-02, ARG-07  every option"
py "$TMP" <<'P'
import subprocess, sys
from uciclient import *
TMP = sys.argv[1]
e = Engine(std=False, cwd=TMP)     # Save Hash writes into the working directory
e.send("uci"); _, _, ls = e.wait("^uciok")
opts = []
for l in ls:
    m = re.match(r"option name (.+?) type (\S+)(?: default (.*?))?(?: min (-?\d+) max (-?\d+))?(?: var .*)?$", l)
    if m: opts.append((m[1], m[2], m[3], m[4], m[5]))
check("options were read", len(opts) >= 100, len(opts))

def say(name, value=None):
    """messages that setoption produces"""
    e.send(f"setoption name {name}" + ("" if value is None else f" value {value}"))
    e.send("isready"); _, line, seen = e.wait("^readyok", 60)
    if line is None: raise SystemExit(f"no readyok after setoption {name} value {value}")
    return [l for l in seen if l.startswith("info string")]

def limited(msgs, name, to):
    return any(name in l and re.search(rf"out of range.*(?<![\d-]){to}$", l) for l in msgs)

bad = {k: [] for k in ("case", "max", "min", "text", "check", "combo", "empty")}
count = dict.fromkeys(bad, 0)
def note(kind, name, good, msgs):
    count[kind] += 1
    if not good: bad[kind].append(f"{name}: {msgs}")

for name, typ, std, lo, hi in opts:
    # UCI-10: the name is independent of upper and lower case
    if typ != "button":
        for n in (name.lower(), name.upper()):
            m = say(n, std if std not in (None, "") else "x")
            note("case", n, not any("unknown option" in l for l in m), m)
    if typ == "spin":
        # UCI-11: the next valid value. A hash of the full size is not allocated here.
        if not name.endswith("Hash"):
            m = say(name, int(hi) + 1); note("max", name, limited(m, name, hi), m)
        m = say(name, int(lo) - 1); note("min", name, limited(m, name, lo), m)
        m = say(name, "abc"); note("text", name, m == [f"info string error: invalid value for {name}"], m)
    elif typ == "check":
        m = say(name, "maybe"); note("check", name, m == [f"info string error: invalid value for {name}"], m)
    elif typ == "combo":
        m = say(name, "NoSuchValue"); note("combo", name, m == [f"info string error: invalid value for {name}"], m)
    elif typ == "string" and std == "<empty>":
        # OPT-02: <empty> is the empty string, no path and no name
        m = say(name, "<empty>"); note("empty", name, not any("error" in l for l in m), m)
    if typ != "button" and std is not None: say(name, std)

TEXT = {"case": "UCI-10: lower and upper case names are known", "max": "UCI-11: one above max is limited to max",
        "min": "UCI-11: one below min is limited to min", "text": "ERR-04: text for a spin option", "check": "ERR-04: wrong value for a check option",
        "combo": "ERR-04: unknown value for a combo option", "empty": "OPT-02: <empty> is accepted"}
for k, t in TEXT.items():
    check(f"{t} ({count[k]} cases)", count[k] > 0 and not bad[k], "; ".join(bad[k][:5]))
e.send("isready"); check("still answers isready", e.wait("^readyok", 10)[1] is not None)
e.quit()

# ARG-07: the same messages for --option
spins = [o for o in opts if o[1] == "spin" and not o[0].endswith("Hash")]
def run(args):
    r = subprocess.run([os.environ["SICE_ENGINE"], "--no-ini", *args], input="isready\nquit\n", capture_output=True, text=True, timeout=60, cwd=TMP)
    return r.stdout.splitlines()
out = run([x for n, _, _, lo, _ in spins for x in ("--option", f"{n}={int(lo) - 1}")])
miss = [n for n, _, _, lo, _ in spins if not limited(out, n, lo)]
check(f"ARG-07: --option limits every spin option ({len(spins)} options)", not miss, ", ".join(miss[:5]))
out = run([x for n, *_ in spins for x in ("--option", f"{n}=abc")])
miss = [n for n, *_ in spins if f"info string error: invalid value for {n}" not in out]
check(f"ARG-07: --option reports text for every spin option ({len(spins)} options)", not miss, ", ".join(miss[:5]))
P
finish
