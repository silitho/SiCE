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
check("four builds", got == [("macos", "apple-silicon"), ("ubuntu", "generic"), ("ubuntu", "x86-64-avx2"), ("windows", "x86-64-avx2")], got)
steps = b["steps"]; pgo = [s for s in steps if "tools/pgo-build.sh" in s.get("run", "")]
check("Linux and macOS build with tools/pgo-build.sh", len(pgo) == 1 and pgo[0].get("if") == "runner.os != 'Windows'")
win = [s for s in steps if s.get("if") == "runner.os == 'Windows'" and "cmake" in s.get("run", "")]
check("Windows builds without PGO", win and not any("PGO" in s["run"] for s in win))
check("perft 5 is checked", any("4865609" in s.get("run", "") for s in steps))
sig = [k for k, j in jobs.items() if j.get("name") == "Same bench signature everywhere"]
check("job Same bench signature everywhere", len(sig) == 1 and jobs[sig[0]]["needs"] == "build")
run = " ".join(s.get("run", "") for s in jobs[sig[0]]["steps"]) if sig else ""
check("it compares four signatures", "-eq 4" in run and "sort -u" in run)
rel = [j for j in jobs.values() if "refs/tags/v" in str(j.get("if", ""))]
check("tags v* publish a release after the signature job", len(rel) == 1 and sig[0] in rel[0]["needs"])
users = [k for k, j in jobs.items() if any("download-artifact" in s.get("uses", "") and "sice-" in str(s.get("with", {})) for s in j.get("steps", []))]
check("tests and release use the built programs", {"test-functional", "test-security", "release"} <= set(users), ", ".join(users))
P
skip "the same signature on all four CI builds: needs a run on GitHub Actions"
finish
