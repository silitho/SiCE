#!/bin/bash
# EXT-68 PGO in the CI, EXT-59 CI workflow: what the workflow file promises. The run itself needs GitHub Actions.
# Pull requests are checked on Linux and Windows, all other runs on macOS as well (ME-316).
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
W="$PROJECT_DIR/.github/workflows/ci.yml"

section "EXT-59, EXT-68 (workflow file)"
if ! python3 -c 'import yaml' 2>/dev/null; then skip "the Python module yaml is not installed"; finish; fi
py "$W" "$TMP" <<'P'
import json, subprocess, sys, tempfile, yaml
from uciclient import *
w = yaml.safe_load(open(sys.argv[1]))
on = w.get("on", w.get(True)); on = on if isinstance(on, dict) else {k: None for k in ([on] if isinstance(on, str) else on)}
aslist = lambda x: x if isinstance(x, list) else [] if x is None else [x]
# expressions are evaluated like GitHub does it
def run_expr(text, ctx, results, raw=False):
    """Value of a GitHub expression (the part that conditions of jobs use)."""
    text = re.sub(r"^\s*\$\{\{(.*)\}\}\s*$", r"\1", str(text), flags=re.S)
    status = {"always": True, "success": all(r == "success" for r in results), "failure": "failure" in results, "cancelled": False}
    def word(m):
        t = m[0]
        if t[0] == "'": return repr(t[1:-1].replace("''", "'"))
        if t in ("true", "false"): return t.capitalize()
        if t.lower() in ("startswith", "contains", "fromjson"): return {"startswith": "starts", "contains": "within", "fromjson": "fromjson"}[t.lower()]
        if t in status: return f"(lambda: {status[t]})"
        if t[0].isalpha(): return repr(ctx.get(re.sub(r"^github\.event\.inputs\.", "inputs.", t), ""))
        return {"&&": " and ", "||": " or ", "!": " not "}.get(t, t)
    code = re.sub(r"'(?:[^']|'')*'|[A-Za-z_][\w.-]*|&&|\|\||!=|==|!", word, text).strip()
    value = eval(f"({code})", {"starts": lambda a, b: str(a).lower().startswith(b.lower()), "within": lambda a, b: b in a, "fromjson": json.loads})
    return value if raw else bool(value)
def matrix(job, event):
    """Entries of the matrix of a job for this event."""
    m = jobs[job]["strategy"]["matrix"]; value = lambda x: run_expr(x, {"github.event_name": event}, [], raw=True) if isinstance(x, str) else x
    return value(value(m)["include"])
of = lambda event, key: aslist((on.get(event) or {}).get(key))
check("starts with pull requests, pushes, every night and by hand, nothing else", set(on) == {"pull_request", "push", "schedule", "workflow_dispatch"}, ", ".join(sorted(on)))
check("pull requests to main", of("pull_request", "branches") == ["main"], of("pull_request", "branches"))
check("pushes to main and tags v*", of("push", "branches") == ["main"] and of("push", "tags") == ["v*"], on.get("push"))
check("no paths are left out", not any(of(e, k) for e in ("pull_request", "push") for k in ("paths", "paths-ignore")))
cron = [x["cron"].split() for x in aslist(on.get("schedule"))]
check("schedule: once every night", len(cron) == 1 and cron[0][2:] == ["*"] * 3 and all(x.isdigit() for x in cron[0][:2]), cron)
jobs = w["jobs"]; b = jobs["build"]
steps = b["steps"]
def script(name, system): return [s["run"] for s in steps if name in s.get("run", "") and s.get("if") == f"runner.os == '{system}'"]
def by_arch(name, cond): return [s["run"] for s in steps if name in s.get("run", "") and s.get("if") == cond]
pgo, lin, uni = script("tools/macos-universal-build.sh", "macOS"), by_arch("tools/universal-build.sh", "matrix.arch == 'universal' && runner.os == 'Linux'"), script("tools/universal-build.sh", "Windows")
armb = by_arch("tools/pgo-build.sh", "matrix.arch == 'arm64'")
check("macOS builds with tools/macos-universal-build.sh", len(pgo) == 1)
check("Linux ARM64: statically linked program with a training run", len(armb) == 1 and "-static" in armb[0])
check("Linux builds with tools/universal-build.sh and a training run", len(lin) == 1 and "PGO=0" not in lin[0])
check("Windows package: tools/universal-build.sh without PGO", len(uni) == 1 and "PGO=0" in uni[0])
win = [s for s in steps if s.get("if") == "runner.os == 'Windows'" and "cmake" in s.get("run", "")]
check("Windows: additional trial build with MSVC", len({s["run"].split(" -B ")[-1].split()[0] for s in win if " -B " in s["run"]}) == 1 and "MSVC" in str(win))
check("perft 5 is checked", any("4865609" in s.get("run", "") for s in steps))
sig = [k for k, j in jobs.items() if j.get("name") == "Same bench signature everywhere"]
check("job Same bench signature everywhere", len(sig) == 1 and jobs[sig[0]]["needs"] == "build")
EVENTS = ("pull_request", "push", "schedule", "workflow_dispatch")
linux, mac, windows = ("ubuntu", "universal", "linux-x86-64"), ("macos", "mac-universal", "macos-universal"), ("windows", "universal", "windows-x86-64")
arm = ("ubuntu", "arm64", "linux-arm64")
for e in EVENTS:
    want = [linux, arm, windows] if e == "pull_request" else [mac, linux, arm, windows]
    got = sorted((x["os"].split("-")[0], x["arch"], x["name"]) for x in matrix("build", e))
    check(f"{e}: builds for " + ", ".join(x[2] for x in want), got == sorted(want), got)
def compare(event, files):
    """The signature job with these files: True if all its scripts succeed."""
    tmp = tempfile.mkdtemp(dir=sys.argv[2]); os.mkdir(tmp + "/signature"); j = jobs[sig[0]]
    for n, x in files.items(): open(f"{tmp}/signature/{n}.txt", "w").write(x + "\n")
    sub = lambda t: re.sub(r"\$\{\{(.*?)\}\}", lambda m: str(run_expr(m[1], {"github.event_name": event}, [], raw=True)), str(t), flags=re.S)
    env = dict(os.environ, GITHUB_STEP_SUMMARY=os.devnull, GITHUB_EVENT_NAME=event)
    for st in j["steps"]:
        if "run" not in st: continue
        for part in (w.get("env"), j.get("env"), st.get("env")): env.update({k: sub(v) for k, v in (part or {}).items()})
        if subprocess.run(["bash", "-e", "-c", sub(st["run"])], cwd=tmp, env=env, capture_output=True).returncode: return False
    return True
for e in EVENTS if sig else ():
    names = [x["name"] for x in matrix("build", e)]; names += [n + "-generic" for n in names if "x86-64" in n] + [n + "-x86-64" for n in names if n == mac[2]]
    full = dict.fromkeys(names, "4017203")
    check(f"{e}: {len(names)} equal signatures are accepted", compare(e, full))
    check(f"{e}: a different or a missing signature is refused", not any(compare(e, {**full, n: "1"}) or compare(e, {k: v for k, v in full.items() if k != n}) for n in names))
bench = " ".join(s.get("run", "") for s in steps if "signature" in s.get("run", ""))
check("Linux and Windows also deliver the signature of the generic engine", "SICE_CPU=generic" in bench and "-generic.txt" in bench)
rel = [j for j in jobs.values() if "refs/tags/v" in str(j.get("if", ""))]
check("tags v* publish a release after the signature job", len(rel) == 1 and sig[0] in rel[0]["needs"])
users = [k for k, j in jobs.items() if any("download-artifact" in s.get("uses", "") and "sice-" in str(s.get("with", {})) for s in j.get("steps", []))]
check("tests and release use the built programs", {"test-functional", "test-security", "release"} <= set(users), ", ".join(users))

# --- which jobs run for which event
def plan(event, ref, inputs=False):
    """Jobs that run if everything succeeds."""
    names = {k for k in ((on.get("workflow_dispatch") or {}).get("inputs") or {})}
    ctx = {"github.event_name": event, "github.ref": ref, "github.ref_name": ref.split("/")[-1], "github.ref_type": "tag" if "/tags/" in ref else "branch",
           "github.repository": "silitho/SiCE", "github.base_ref": "main" if event == "pull_request" else ""}
    ctx.update({"inputs." + n: inputs for n in names})
    done = {}
    def state(k):
        if k not in done:
            r = [state(n) for n in aslist(jobs[k].get("needs"))]; cond = jobs[k].get("if")
            free = cond is not None and re.search(r"\b(always|success|failure|cancelled)\(\)", str(cond))
            ok = (cond is None or run_expr(cond, ctx, r)) and (free or all(x == "success" for x in r))
            done[k] = "success" if ok else "skipped"
        return done[k]
    return {k for k in jobs if state(k) == "success"}

# --- functional tests: Linux always, macOS everywhere except in pull requests
for e in EVENTS:
    got = sorted((x["os"].split("-")[0], x["build"]) for x in matrix("test-functional", e))
    check(f"{e}: functional tests on Linux" + (" only" if e == "pull_request" else " and macOS"), got == ([] if e == "pull_request" else [(mac[0], mac[2])]) + [(linux[0], linux[2])], got)
group = lambda *words: {k for k in jobs if any(x in k for x in words)}
must = {"build", "test-functional", "test-security", "test-windows"} | set(sig)
extra = {x: group(x) for x in ("ext", "fuzz", "valgrind", "perf", "long")}
check("jobs for EXT, fuzz, valgrind, performance and long tests exist", all(extra.values()), extra)
extras = set().union(*extra.values())
MAIN, TAG, PR = "refs/heads/main", "refs/tags/v1.0.0", "refs/pull/1/merge"
runs = {"pull request": plan("pull_request", PR), "push to main": plan("push", MAIN), "tag": plan("push", TAG),
        "night": plan("schedule", MAIN), "by hand, nothing chosen": plan("workflow_dispatch", MAIN), "by hand, all chosen": plan("workflow_dispatch", MAIN, True)}
for name, r in runs.items():
    check(f"{name}: build, signature, functional, security and Windows tests run", must <= r, sorted(must - r))
for name in ("pull request", "push to main", "by hand, nothing chosen"):
    check(f"{name}: no further tests", not extras & runs[name], sorted(extras & runs[name]))
for name in ("night", "by hand, all chosen"):
    check(f"{name}: all further tests run", extras <= runs[name], sorted(extras - runs[name]))
def before(k): return set(aslist(jobs[k].get("needs"))).union(*[before(n) for n in aslist(jobs[k].get("needs"))])
tests = (must | extras) - {"build"} - set(sig)
check("all tests come after build and signature", all({"build", *sig} <= before(k) for k in tests), sorted(k for k in tests if not {"build", *sig} <= before(k)))
releases = [k for k, j in jobs.items() if j in rel]
check("the release job runs for tags only", [n for n, r in runs.items() if set(releases) & r] == ["tag"], [n for n, r in runs.items() if set(releases) & r])

# --- the job All checks passed: its script is run with made-up results
gate = [k for k, j in jobs.items() if j.get("name") == "All checks passed"]
check("job All checks passed", len(gate) == 1)
if gate:
    g = jobs[gate[0]]; needs = aslist(g["needs"])
    check("it runs in every case", all(gate[0] in r for r in runs.values()) and "always()" in str(g.get("if")), g.get("if"))
    check("it needs all tests", must | extras <= set(needs), sorted((must | extras) - set(needs)))
    def verdict(**changed):
        """Exit code 0 of all steps with these results of the needed jobs."""
        res = {k: changed.get(k.replace("-", "_"), "success") for k in needs}
        def fill(m):
            e = m[1].strip()
            if re.fullmatch(r"toJSON\(needs\)", e, re.I): return json.dumps({k: {"result": v, "outputs": {}} for k, v in res.items()}, indent=2)
            m2 = re.fullmatch(r"needs\.([\w-]+)\.result", e)
            if m2: return res[m2[1]]
            m3 = re.fullmatch(r"toJSON\(needs\.\*\.result\)", e, re.I)
            if m3: return json.dumps(list(res.values()))
            m4 = re.fullmatch(r"join\(needs\.\*\.result, *'(.*)'\)", e)
            if m4: return m4[1].join(res.values())
            if e == "github.event_name": return "push"
            raise ValueError("unknown expression: " + e)
        sub = lambda t: re.sub(r"\$\{\{(.*?)\}\}", fill, str(t))
        for s in g["steps"]:
            if "run" not in s: continue
            env = dict(os.environ, GITHUB_STEP_SUMMARY=os.devnull, GITHUB_OUTPUT=os.devnull)
            for part in (w.get("env"), g.get("env"), s.get("env")): env.update({k: sub(v) for k, v in (part or {}).items()})
            if subprocess.run(["bash", "-e", "-o", "pipefail", "-c", sub(s["run"])], env=env, capture_output=True).returncode: return False
        return True
    low = lambda k: k.replace("-", "_")
    check("green if everything passed", verdict())
    check("green if the further tests were skipped", verdict(**{low(k): "skipped" for k in extras}))
    for r in ("failure", "cancelled", "skipped"):
        wrong = [k for k in sorted(must) if verdict(**{low(k): r})]
        check(f"red if one of the five required jobs is {r}", not wrong, wrong)
    for r in ("failure", "cancelled"):
        wrong = [k for k in sorted(extras) if verdict(**{low(k): r})]
        check(f"red if a further test is {r}", not wrong, wrong)

# --- rights, pinned actions, licences
writes = lambda p: p == "write-all" or isinstance(p, dict) and "write" in p.values()
check("the workflow has read rights only", w.get("permissions") == "read-all" or isinstance(w.get("permissions"), dict) and not writes(w["permissions"]), w.get("permissions"))
check("only the release job may write", [k for k, j in jobs.items() if writes(j.get("permissions"))] == releases, [k for k, j in jobs.items() if writes(j.get("permissions"))])
uses = [u for j in jobs.values() for u in [j.get("uses")] + [s.get("uses") for s in j.get("steps", [])] if u and not u.startswith("./")]
loose = [u for u in uses if not re.search(r"@[0-9a-f]{40}$", u)]
check("all actions are pinned to a commit", uses and not loose, sorted(set(loose)))
packs = " ".join(str(s) for k in ["build"] + releases for s in jobs[k]["steps"])
root = os.environ["SICE_PROJECT_DIR"]
called = " ".join(open(os.path.join(root, f), encoding="utf-8").read() for f in set(re.findall(r"tools/[\w./-]+\.sh", packs)) if os.path.exists(os.path.join(root, f)))
check("the packages get a folder licenses", "licenses" in packs + called)
P
section "EXT-59  restart of runs without a free computer"
R="$PROJECT_DIR/.github/workflows/rerun.yml"
if [ ! -f "$R" ]; then fail "the file .github/workflows/rerun.yml exists"
elif ! command -v jq >/dev/null 2>&1; then skip "jq is not installed"
else py "$R" "$TMP" <<'P'
import json, sys, yaml
from uciclient import *
w = yaml.safe_load(open(sys.argv[1])); on = w.get("on", w.get(True)); tmp = sys.argv[2]
check("starts after a finished run of the CI only", list(on) == ["workflow_run"] and on["workflow_run"] == {"workflows": ["SiCE CI"], "types": ["completed"]}, on)
j, = w["jobs"].values(); cond = j["if"]
check("only failed runs, at most five restarts", re.search(r"conclusion == 'failure'", cond) and re.search(r"run_attempt < 6\b", cond), cond)
check("no code is checked out, no other rights than actions", w.get("permissions") == {} and j["permissions"] == {"actions": "write"} and not any("uses" in s for s in j["steps"]))
step, = j["steps"]
# a gh that answers from files and writes down what is started
os.makedirs(tmp + "/bin", exist_ok=True)
open(tmp + "/bin/gh", "w").write("""#!/bin/bash
shift; q=.; url=; post=
while [ $# -gt 0 ]; do case "$1" in --jq) q="$2"; shift;; -X) post="$2"; shift;; *) url="$1";; esac; shift; done
if [ -n "$post" ]; then echo "$post $url" >> "$FAKE/started"; exit; fi
case "$url" in */jobs*) jq -r "$q" "$FAKE/jobs.json";; *) jq -r "$q" "$FAKE/runs.json";; esac
"""); os.chmod(tmp + "/bin/gh", 0o755)
def job(name, conclusion, steps=0, runner=0): return {"name": name, "conclusion": conclusion, "steps": [{}] * steps, "runner_id": runner}
def started(jobs, newer=False):
    if os.path.exists(tmp + "/started"): os.remove(tmp + "/started")
    json.dump({"jobs": jobs + [job("All checks passed", "failure", 3, 7)]}, open(tmp + "/jobs.json", "w"))
    run = lambda i, b="topic": {"id": i, "event": "pull_request", "head_branch": b, "head_repository": {"id": 1}}
    json.dump({"workflow_runs": [run(50)] + ([run(60)] if newer else [run(60, "another")])}, open(tmp + "/runs.json", "w"))
    env = {**os.environ, "PATH": tmp + "/bin:" + os.environ["PATH"], "FAKE": tmp, "GH_TOKEN": "x", "REPO": "repos/a/b", "ID": "50", "GITHUB_STEP_SUMMARY": "/dev/null"}
    r = subprocess.run(["bash", "-e", "-c", step["run"]], cwd=tmp, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return r.returncode, open(tmp + "/started").read().strip() if os.path.exists(tmp + "/started") else ""
good, waiting = job("linux", "success", 9, 5), job("macos", "cancelled")
again = (0, "POST repos/a/b/actions/runs/50/rerun-failed-jobs")
for text, jobs, newer, want in (("a job without a computer: restarted", [good, waiting], False, again), ("two of them, one skipped job", [good, waiting, waiting, job("x", "skipped")], False, again),
                                ("a job that really failed: not restarted", [good, job("linux tests", "failure", 9, 5)], False, (0, "")),
                                ("one failed, one without a computer: not restarted", [waiting, job("linux tests", "failure", 9, 5)], False, (0, "")),
                                ("cancelled while running: not restarted", [good, job("macos", "cancelled", 4, 5)], False, (0, "")),
                                ("newer run of the same branch: not restarted", [good, waiting], True, (0, ""))):
    got = started(jobs, newer); check(text, got == want, got)
P
fi
section "EXT-59, EXT-68, BLD-01, BLD-02  last successful run on GitHub"
if [ "$SICE_NETWORK" != 1 ]; then skip "the same signature on all CI builds: asks GitHub (SICE_NETWORK=1)"
else py <<'P'
import json
from uciclient import *
API = "https://api.github.com/repos/silitho/SiCE/actions"
def get(path):
    r = subprocess.run(["curl", "-sSf", "--max-time", "30", API + path], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return json.loads(r.stdout) if r.returncode == 0 else None
runs = get("/workflows/ci.yml/runs?status=success&branch=main&per_page=1")
run = runs and runs["workflow_runs"] and runs["workflow_runs"][0]
jobs = run and get(f"/runs/{run['id']}/jobs?per_page=100")
if not jobs: skip("no answer from GitHub or no successful run")
else:
    jobs = {j["name"]: j for j in jobs["jobs"]}
    def good(job, *steps):
        j = jobs.get(job, {}); done = {s["name"] for s in j.get("steps", []) if s["conclusion"] == "success"}
        return j.get("conclusion") == "success" and all(s in done for s in steps)
    where = f"run {run['id']}, {run['event']}, commit {run['head_sha'][:7]}"
    for job in ("linux-x86-64", "linux-arm64", "macos-universal", "windows-x86-64"): check(f"{job}: built, bench and perft", good(job, "Bench", "Perft check"), where)
    check("Windows: builds with MSVC", good("windows-x86-64", "Configure (MSVC check)", "Build (MSVC check)"))
    check("Windows: MSVC refuses apple-silicon", good("windows-x86-64", "MSVC refuses apple-silicon"))
    check("the same bench signature everywhere", good("Same bench signature everywhere"))
P
fi
finish
