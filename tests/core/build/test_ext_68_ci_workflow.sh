#!/bin/bash
# EXT-68 PGO in the CI, EXT-59 CI workflow: what the workflow file promises. The run itself needs GitHub Actions.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
W="$PROJECT_DIR/.github/workflows/ci.yml"

section "EXT-59, EXT-68 (workflow file)"
if ! python3 -c 'import yaml' 2>/dev/null; then skip "the Python module yaml is not installed"; finish; fi
py "$W" <<'P'
import sys, yaml
from uciclient import *
w = yaml.safe_load(open(sys.argv[1]))
on = w.get("on", w.get(True)); on = set(on) if isinstance(on, (dict, list)) else {on}
check("starts only by hand", on == {"workflow_dispatch"}, ", ".join(sorted(on)))
jobs = w["jobs"]; b = jobs["build"]; m = b["strategy"]["matrix"]["include"]
got = sorted((x["os"].split("-")[0], x["arch"]) for x in m)
check("three builds", got == [("macos", "apple-silicon"), ("ubuntu", "universal"), ("windows", "universal")], got)
steps = b["steps"]
def script(name, system): return [s["run"] for s in steps if name in s.get("run", "") and s.get("if") == f"runner.os == '{system}'"]
pgo, lin, uni = script("tools/pgo-build.sh", "macOS"), script("tools/universal-build.sh", "Linux"), script("tools/universal-build.sh", "Windows")
check("macOS builds with tools/pgo-build.sh", len(pgo) == 1)
check("Linux builds with tools/universal-build.sh and a training run", len(lin) == 1 and "PGO=0" not in lin[0])
check("Windows package: tools/universal-build.sh without PGO", len(uni) == 1 and "PGO=0" in uni[0])
win = [s for s in steps if s.get("if") == "runner.os == 'Windows'" and "cmake" in s.get("run", "")]
check("Windows: additional trial build with MSVC", len({s["run"].split(" -B ")[-1].split()[0] for s in win if " -B " in s["run"]}) == 1 and "MSVC" in str(win))
check("perft 5 is checked", any("4865609" in s.get("run", "") for s in steps))
sig = [k for k, j in jobs.items() if j.get("name") == "Same bench signature everywhere"]
check("job Same bench signature everywhere", len(sig) == 1 and jobs[sig[0]]["needs"] == "build")
run = " ".join(s.get("run", "") for s in jobs[sig[0]]["steps"]) if sig else ""
check("it compares five signatures", "-eq 5" in run and "sort -u" in run)
bench = " ".join(s.get("run", "") for s in steps if "signature" in s.get("run", ""))
check("Linux and Windows also deliver the signature of the generic engine", "SICE_CPU=generic" in bench and "-generic.txt" in bench)
rel = [j for j in jobs.values() if "refs/tags/v" in str(j.get("if", ""))]
check("tags v* publish a release after the signature job", len(rel) == 1 and sig[0] in rel[0]["needs"])
users = [k for k, j in jobs.items() if any("download-artifact" in s.get("uses", "") and "sice-" in str(s.get("with", {})) for s in j.get("steps", []))]
check("tests and release use the built programs", {"test-functional", "test-security", "release"} <= set(users), ", ".join(users))
P
skip "the same signature on all CI builds: needs a run on GitHub Actions"
finish
