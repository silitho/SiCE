#!/bin/bash
# EXT-73 more human errors in time trouble (FR-169). Checks the values SiCE reports and that the moves get worse.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-73"
py <<'P'
from uciclient import *
ON = {"UCI_LimitStrength": "true", "UCI_Elo": 1200, "HumanErrors": "true"}
BLACK = "startpos moves e2e4"

class Player:
    def __init__(self, **changes):
        self.e = Engine({**ON, **changes})
        self.e.option("Ponder", "false"); self.e.ready()
        m = [re.search(r"moveerror (\d+) blundererror \d+ blunderpercent (\d+)", l) for l in self.e.log if l.startswith("info string strength:")]
        self.base = tuple(int(x) for x in m[-1].groups()) if m and m[-1] else None
    def go(self, clock, pos="startpos"):
        """Values of the time trouble message, None without a message."""
        _, best, ls = self.e.go(pos, clock)
        f = [re.match(r"^info string time trouble: moveerror (\d+) blunderpercent (\d+)$", l) for l in ls if "time trouble" in l]
        if best is None or len(f) > 1 or (f and not f[0]):
            return "?", best, [l for l in ls if "string" in l]
        return tuple(int(x) for x in f[0].groups()) if f else None
    def expect(self, trouble):
        """trouble in percent; the SPEC rounds down"""
        m, b = self.base
        return m * (100 + trouble) // 100, b * (100 + 2 * trouble) // 100

p = Player()
check("strength message with moveerror and blunderpercent", p.base and min(p.base) > 0, p.base)
def message(text, clock, trouble, pos="startpos"):
    r, want = p.go(clock, pos), p.expect(trouble)
    check(f"{text}: {want}", r == want, r)
def silent(text, clock, pos="startpos", player=None):
    r = (player or p).go(clock, pos); check(f"{text}: no message", r is None, r)

silent("60 s left, opponent 1 s", "wtime 60000 btime 1000")
silent("exactly 30 s", "wtime 30000 btime 30000")
message("27 s", "wtime 27000 btime 60000", 10)
message("15 s", "wtime 15000 btime 60000", 50)
message("3 s", "wtime 3000 btime 60000", 90)
message("0 s", "wtime 0 btime 60000", 100)
silent("60 s again: the values of the last move are gone", "wtime 60000 btime 60000")
message("Black to move, 15 s", "wtime 60000 btime 15000", 50, BLACK)
silent("Black to move, only White's clock is low", "wtime 1000 btime 60000", BLACK)
message("increment counts 10 times: 5 s + 1 s", "wtime 5000 btime 60000 winc 1000", 50)
message("the opponent's increment does not count", "wtime 15000 btime 60000 binc 3000", 50)
silent("increment 3 s", "wtime 1000 btime 1000 winc 3000")
silent("3 s for 1 move", "wtime 3000 btime 3000 movestogo 1")
message("5 s for 10 moves count as 15 s", "wtime 5000 btime 5000 movestogo 10", 50)
message("30 moves to go: no factor", "wtime 15000 btime 15000 movestogo 30", 50)
silent("movetime", "wtime 1000 btime 1000 movetime 100")
silent("depth without a clock", "depth 2")
p.e.ready(); p.e.send("position startpos"); p.e.send("go infinite"); time.sleep(0.3); p.e.send("stop")
_, l, ls = p.e.wait("^bestmove", 10); check("infinite: no message", l and not any("time trouble" in x for x in ls))
# The mate rules of EXT-55 still hold.
p.e.ready(); _, best, _ = p.e.go("fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1", "wtime 0 btime 60000"); check("mate in 1 is played at 0 s", best == "a1a8", best)
p.e.quit()

LOW = "wtime 0 btime 60000"
for text, changes in (("HumanErrors false", {"HumanErrors": "false"}), ("UCI_LimitStrength false", {"UCI_LimitStrength": "false"}),
                      ("both values fixed", {"MoveError": 50, "BlunderPercent": 5})):
    q = Player(**changes); silent(f"{text}, 0 s", LOW, player=q); q.e.quit()
q = Player(MoveError=50); r = q.go(LOW); want = (50, q.base[1] * 3)
check(f"MoveError 50 is kept, BlunderPercent rises: {want}", r == want and q.base[0] == 50, (r, q.base)); q.e.quit()
q = Player(BlunderPercent=5); r = q.go(LOW); want = (q.base[0] * 2, 5)
check(f"BlunderPercent 5 is kept, MoveError rises: {want}", r == want and q.base[1] == 5, (r, q.base)); q.e.quit()
q = Player(); a = [q.go("wtime 6000 btime 60000") for _ in range(2)]; q.e.quit(); r = Player(); b = r.go("wtime 6000 btime 60000"); r.e.quit()
check("same RandomSeed, same values", a == [b, b] and isinstance(b, tuple), (a, b))
P

section "EXT-73  the played moves get worse"
py <<'P'
from uciclient import *
# depth 1 is finished with either clock, so only the error window differs; the loss is the score of the best line minus that of the played one
fens = wac(300)[::2]
def losses(clock):
    e = Engine({"UCI_LimitStrength": "true", "UCI_Elo": 1200, "HumanErrors": "true", "SimulateThinkingTime": "false"}); out = []
    for f in fens:
        _, best, ls = e.go("fen " + f, clock + " depth 1", 10)
        lines = [l for l in infos(ls) if "multipv" in l and "bound" not in l]
        cp = {l.split(" pv ")[1].split()[0]: int(value(l, "cp")) for l in lines if " score cp " in l}
        out.append(max(cp.values()) - cp[best] if best in cp and len(cp) >= 2 else None)
    e.quit(); return out
a, b = losses("wtime 60000 btime 60000"), losses("wtime 1000 btime 1000")
both = [(x, y) for x, y in zip(a, b) if x is not None and y is not None]
x, y = (sum(v) / max(1, len(both)) for v in zip(*both))
check("average loss per move is higher at 1 s than at 60 s", len(both) >= 80 and y > 1.2 * x > 0, f"{x:.0f} -> {y:.0f} cp, {len(both)} positions")
P

section "EXT-73  xboard"
out="$( { printf '%s\n' xboard "protover 2" "option UCI_LimitStrength=1" "option UCI_Elo=1200" "option HumanErrors=1" new "level 40 1 0" "time 500" "otim 6000" "usermove e2e4"; sleep 5; echo quit; } | sice 2>&1)"
has "SiCE moves with 5 s on its clock" "$out" '^move [a-h][78][a-h][1-8]'
hasnt "no message" "$out" 'time trouble'
finish
