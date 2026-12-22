#!/bin/bash
# EXT-08 online services. No request leaves the computer: a local proxy that never answers stands in for the
# services. SICE_NETWORK=1 additionally asks chessdb.cn and the Lichess tablebase, up to three times each: an answer
# that takes longer than 1 s is dropped without a message, as the SPEC wants it.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

section "EXT-08"
hasnt "normal build: no online options" "$(uci)" '^option name Online'
if ! build online sice -DSICE_ONLINE=ON; then
    if printf '%s\n' "$CMAKE_OUT" | grep -qi curl; then skip "SICE_ONLINE=ON: libcurl is missing"; else fail "build with SICE_ONLINE=ON" "$CMAKE_OUT"; fi
    finish
fi
export SICE_ENGINE="$BUILD_DIR/sice"
py <<'P'
import socket
from uciclient import *
hits = []
srv = socket.socket(); srv.bind(("127.0.0.1", 0)); srv.listen(16); held = []
def serve():
    while True:
        c, _ = srv.accept(); hits.append(time.perf_counter()); held.append(c)      # accepts and stays silent
threading.Thread(target=serve, daemon=True).start()
clean = dict(os.environ)
for k in ("no_proxy", "NO_PROXY"): os.environ.pop(k, None)
for k in ("http_proxy", "https_proxy", "HTTPS_PROXY", "all_proxy", "ALL_PROXY"): os.environ[k] = "http://127.0.0.1:%d" % srv.getsockname()[1]
KQK = "fen 8/8/8/8/8/8/k7/4K2Q w - - 0 1"

e = Engine(); e.send("uci"); _, _, ls = e.wait("^uciok")
for o in ("OnlineBook type check default false", "OnlineBookLimit type spin default 20 min 0 max 500", "OnlineSyzygy type check default false"):
    check("option " + o.split()[0], "option name " + o in ls)
ms, m, _ = e.go("startpos", "movetime 300"); e.go(KQK, "movetime 100")
check("options off: no connection", not hits and m, len(hits))

e.option("OnlineBook", "true"); e.option("OnlineSyzygy", "true")
for g in ("depth 5", "nodes 2000", "searchmoves e2e4 movetime 100", "wtime 4000 btime 4000"):
    e.send("ucinewgame"); e.go("startpos", g); check(f"go {g}: no request", not hits, len(hits)); hits.clear()
e.option("MultiPV", 2); e.go("startpos", "movetime 100"); check("MultiPV 2: no request", not hits, len(hits)); hits.clear(); e.option("MultiPV", 1)

e.send("ucinewgame"); ms, m, ls = e.go("startpos", "wtime 60000 btime 60000", 20); n = len(hits)
if not n: skip("requests through the local proxy are not visible here")
else:
    check("no answer: bestmove from the normal search", m and any(l.startswith("info depth") for l in ls), m)
    check("no online message", not any("info string online" in l for l in ls))
    hits.clear(); e.go("startpos moves e2e4 e7e5", "wtime 60000 btime 60000", 20)
    check("no further book request until ucinewgame", not hits, len(hits))
    hits.clear(); e.send("ucinewgame"); t0 = time.perf_counter(); e.ready(); e.send("position startpos"); t0 = e.send("go movetime 3000")
    t, _, _ = e.wait("^info depth 1 ", 10); check("waiting time at most about 1 s", t and 0.5 <= t - t0 <= 1.3, f"{t - t0:.2f} s" if t else "")
    e.wait("^bestmove", 10)
    e.option("OnlineBook", "false"); hits.clear(); e.go("startpos", "movetime 1500"); check("OnlineSyzygy asks only with 7 pieces or fewer", not hits, len(hits))
    hits.clear(); e.go(KQK, "movetime 1500"); check("OnlineSyzygy asks with 3 pieces", len(hits) >= 1, len(hits))
e.quit()

if os.environ.get("SICE_NETWORK") != "1": skip("answers of the real services (SICE_NETWORK=1)")
else:
    os.environ.clear(); os.environ.update(clean); e = Engine({"OnlineBook": "true", "OnlineSyzygy": "true"})
    for name, pos, want in (("online book", "startpos", r"^info string online book: [a-h][1-8]"), ("online syzygy", KQK, r"^info string online syzygy: .* dtz -?\d+")):
        for n in range(1, 4):
            e.send("ucinewgame"); _, m, ls = e.go(pos, "movetime 3000"); hit = [l for l in ls if re.match(want, l)]
            if m and hit: break
        check(name, m and hit, f"attempt {n}: {hit}")
    e.quit()
P
finish
