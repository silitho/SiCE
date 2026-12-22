#!/bin/bash
# OPT-01 the option table is complete, ZIEL-01 no option for a neural network
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "OPT-01"
py "$PROJECT_DIR/docs/SPEC.md" "$PROJECT_DIR/profiles" <<'P'
import glob, sys
from uciclient import *
spec = open(sys.argv[1], encoding="utf-8").read()
table = {}
for n, typ, std, rng in re.findall(r"^\| `([^`]+)` \| (spin|check|string|button|combo) \| ([^|]*) \| ([^|]*) \|", spec.split("\n## 5.")[1].split("\n## 6.")[0], re.M):
    table[n.lower()] = (n, typ, std.strip(" `"), [int(x.replace("−", "-")) for x in re.findall(r"(?:(?<=–)|^)[−-]?\d+", rng.strip())] if typ == "spin" else None)
e = Engine(std=False); e.send("uci"); _, _, ls = e.wait("^uciok"); e.quit()
have = {}
for l in ls:
    m = re.match(r"option name (.+?) type (\S+)(?: default (.*?))?(?: min (-?\d+) max (-?\d+))?(?: var .*)?$", l)
    if m: have[m[1].lower()] = m
check("the table of section 5 was read", len(table) >= 25, len(table))
for k, (n, typ, std, rng) in table.items():
    m = have.get(k)
    good = m and m[2] == typ and (typ == "button" or (m[3] or "").strip() == std) and (rng is None or [int(m[4]), int(m[5])] == rng)
    check(f"{n}: type, default and range", good, m[0] if m and not good else ("missing" if not m else ""))
# every other option has to be named in the SPEC or be a parameter of a Rodent profile (section 10)
rodent = set()
for f in glob.glob(sys.argv[2] + "/*.txt"):
    rodent |= {x.lower() for x in re.findall(r"^\s*setoption name (.+?) value", open(f, errors="replace").read(), re.M | re.I)}
named = {x.lower() for x in re.findall(r"`([^`]+)`", spec)}
extra = [have[k][1] for k in have if k not in table and k not in named and k not in rodent]
check("no option that neither the SPEC nor a Rodent profile knows", not extra, ", ".join(extra) or f"{len(have)} options")
check("ZIEL-01: no option for a network", not [k for k in have if "nnue" in k or "evalfile" in k or "network" in k])
P
finish
