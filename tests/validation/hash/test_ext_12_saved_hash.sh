#!/bin/bash
# EXT-12 saved hash table
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "EXT-12"
echo "Das ist keine Hashdatei." > "$TMP/text.hash"
py "$TMP" <<'P'
import sys
from uciclient import *
tmp = sys.argv[1]; H = tmp + "/t.hash"
POS = "fen " + wac(2)[1]

def last(lines): return int(value(infos(lines)[-1], "nodes"))
def press(e, name, pattern):
    time.sleep(0.3)                     # directly after bestmove: test_ext_12_after_bestmove.sh
    e.send("setoption name " + name)
    return e.wait(pattern, 20)[1]

e = Engine()
e.send("uci"); _, _, ls = e.wait("^uciok")
check("option Hash File", "option name Hash File type string default sice.hash" in ls)
for b in ("Save Hash to File", "Load Hash from File"): check("button " + b, f"option name {b} type button" in ls)
check("option Never Clear Hash", "option name Never Clear Hash type check default false" in ls)

e.option("Hash", 32); e.option("Hash File", H); e.send("ucinewgame")
_, _, ls = e.go(POS, "depth 16", 60); cold = last(ls)
l = press(e, "Save Hash to File", "^info string")
check("message after saving", l == f"info string hash saved: {H} (32 MB)", l)
e.quit()

e = Engine({"Hash File": H})            # new process with Hash 16
l = press(e, "Load Hash from File", "^info string")
check("message after loading", l == f"info string hash loaded: {H} (32 MB)", l)
e.send("uci"); _, _, ls = e.wait("^uciok")
e.quit()

# A single position proves nothing: with a filled table the search takes another way, which is longer in some of them.
# "deutlich weniger" has no number in the SPEC: at most 80 % over 25 positions is used here
colds, warms = 0, 0
for i, f in enumerate(wac(25)):
    P = f"{tmp}/p.hash"
    e = Engine({"Hash": 32, "Hash File": P}); colds += last(e.go("fen " + f, "depth 16", 60)[2])
    press(e, "Save Hash to File", "^info string hash saved"); e.quit()
    e = Engine({"Hash File": P}); press(e, "Load Hash from File", "^info string hash loaded")
    warms += last(e.go("fen " + f, "depth 16", 60)[2]); e.quit()
check("25 positions, depth 16 after loading: at most 80 % of the nodes", warms <= 0.8 * colds, f"{warms} instead of {colds}, {100 * warms // colds} %")

e = Engine({"Hash File": H})
_, _, ls = e.go(POS, "depth 16", 60)
check("without loading the new process starts cold", last(ls) > cold / 2, f"{last(ls)}")
for path, want, text in ((tmp + "/text.hash", "not a SiCE hash file: ", "text file"),
                         (tmp + "/gibtsnicht.hash", "cannot read ", "missing file")):
    e.option("Hash File", path); l = press(e, "Load Hash from File", "^info string")
    check(text, l == "info string error: " + want + path, l)
data = open(H, "rb").read(); cut = tmp + "/cut.hash"; open(cut, "wb").write(data[:len(data) // 2])
e.option("Hash File", cut); l = press(e, "Load Hash from File", "^info string")
check("truncated file", l == "info string error: hash file is truncated: " + cut, l)
bad = tmp + "/gibtsnicht/x.hash"
e.option("Hash File", bad); l = press(e, "Save Hash to File", "^info string")
check("folder does not exist", l == "info string error: cannot write " + bad, l)
check("still responds", e.ready())
e.quit()

n = {}
for keep in ("false", "true"):
    e = Engine({"Never Clear Hash": keep})
    a = last(e.go("startpos", "depth 12", 60)[2]); e.send("ucinewgame")
    n[keep] = (a, last(e.go("startpos", "depth 12", 60)[2])); e.quit()
check("Never Clear Hash true: fewer nodes after ucinewgame", n["true"][1] < n["true"][0], n["true"])
check("Never Clear Hash false: same nodes after ucinewgame", n["false"][1] == n["false"][0], n["false"])
P
finish
