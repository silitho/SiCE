#!/bin/bash
# EXT-23 XBoard protocol
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-23"
py <<'P'
import sys
from uciclient import *
e = Engine(std=False)
e.send("xboard"); e.send("protover 2"); _, l, ls = e.wait("^feature done=1", 5)
check("feature lines, last feature done=1", l is not None)
f = " ".join(x for x in ls if x.startswith("feature "))
for w in ("ping=1", "setboard=1", "usermove=1", "time=1", "sigint=0", "analyze=1", "memory=1", "smp=1", 'egt="syzygy"', 'variants="normal,fischerandom"', 'myname="SiCE '):
    check(w, w in f)
check("feature option lines", f.count('feature option="') > 10)
for o in ("Hash", "Threads", "SyzygyPath", "Ponder", "UCI_Chess960", "UCI_EngineAbout"): check(f"no feature option for {o}", f'option="{o} -' not in f)
e.send("ping 7"); check("ping 7", e.wait("^pong 7$", 5)[1])
for x in ("new", "post", "level 40 1 0", "time 6000", "otim 6000", "usermove e2e4"): e.send(x)
_, l, ls = e.wait("^move [a-h][1-8][a-h][1-8]", 20)
check("answer to e2e4", l, l); check("thinking lines", any(re.match(r"^ *\d+ -?\d+ \d+ \d+ \S", x) for x in ls))
for x in ("new", "force", "setboard 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1", "sd 6", "go"): e.send(x)
_, l, ls = e.wait("^1-0", 10); check("move a1a8 and 1-0 {White mates}", l == "1-0 {White mates}" and "move a1a8" in ls, l)
for x in ("new", "usermove e2e5"): e.send(x)
check("Illegal move: e2e5", e.wait("^Illegal move: e2e5", 5)[1])
e.send("setboard kein fen"); check("tellusererror Illegal position", e.wait("^tellusererror Illegal position", 5)[1])
e.send("gibtsnicht"); check("Error (unknown command)", e.wait(r"^Error \(unknown command\): gibtsnicht", 5)[1])
for x in ("new", "post", "analyze"): e.send(x)
_, l, ls = e.wait(r"^ *8 -?\d+ \d+ \d+ ", 15); check("analyze: thinking lines, no move", l and not any(x.startswith("move") for x in ls))
e.send("usermove e2e4"); _, l, ls = e.wait(r"^ *6 -?\d+ \d+ \d+ ", 15); check("analyze goes on after usermove", l and not any(x.startswith("move") for x in ls))
e.send("exit"); e.send("ping 8"); check("exit ends analyze", e.wait("^pong 8$", 5)[1])
for x in ("new", "variant fischerandom", "force", "setboard bqnb1rkr/pp3ppp/3ppn2/2p5/5P2/P2P4/NPP1P1PP/BQ1BNRKR w HFhf - 2 9", "sd 5", "go"): e.send(x)
check("variant fischerandom: move", e.wait("^move (O-O|[a-h][1-8][a-h][1-8])", 10)[1])
# A ping sent as soon as the move is there: pong never overtakes the result (ME-267).
# All cores are kept busy meanwhile, on a quiet machine the old error never showed.
load = [subprocess.Popen([sys.executable, "-c", "while True: pass"]) for _ in range(2 * (os.cpu_count() or 4))]
bad = seen = 0
for i in range(1000):
    for x in ("new", "force", "setboard 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1", "sd 2", "go"): e.send(x)
    e.wait("^move a1a8", 5); e.send(f"ping {1000 + i}"); _, l, ls = e.wait(f"^pong {1000 + i}$", 5)
    seen += l is not None; bad += "1-0 {White mates}" not in ls
for x in load: x.kill(); x.wait()
check("1000 pings right after the move: the result comes first", seen == 1000 and bad == 0, f"{bad} times pong came first")
check("quit: exit code 0", e.quit() == 0)

# Two instances play a game with 3 s + 0.1 s per side. Without an increment only about 30 ms were left at the end
# of a long game, less than a hiccup of the machine (ME-273).
en = [Engine(std=False), Engine(std=False)]
for x in en:
    for c in ("xboard", "protover 2"): x.send(c)
    x.wait("^feature done=1", 5)
    for c in ("new", "level 0 0:03 0.1", "force"): x.send(c)
clock = [3.0, 3.0]; n = 0; result = None; last = None
while n < 600 and result is None:
    a = en[n % 2]
    if last: a.send("usermove " + last)
    a.send(f"time {int(clock[n % 2] * 100)}"); a.send(f"otim {int(clock[1 - n % 2] * 100)}")
    t0 = a.send("go"); t, l, ls = a.wait("^(move |1-0|0-1|1/2-1/2)", 10)
    if l is None: result = "no answer"; break
    clock[n % 2] -= t - t0
    if clock[n % 2] <= 0: result = "loss on time"; break
    clock[n % 2] += 0.1
    if not l.startswith("move "): result = l; break
    last = l[5:]; a.send("force"); a.send("ping 1"); _, _, ls = a.wait("^pong 1", 5)
    r = [x for x in ls if re.match("^(1-0|0-1|1/2-1/2)", x)]
    if r: result = r[0]
    n += 1
check("two instances play a game to the end", result and re.match("^(1-0|0-1|1/2-1/2) ", result), f"{result}, {n} half moves, clocks {clock[0]:.2f}/{clock[1]:.2f} s")
for x in en: x.quit()
P
finish
