#!/bin/bash
# UCI-01 to UCI-04, UCI-10, UCI-11, UCI-16, OPT-02, MOD-01 to MOD-07
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "UCI-01, MOD-02  answer to uci"
out="$(printf 'uci\n' | sice 2>&1)"
has "id name with SemVer version" "$out" '^id name SiCE [0-9]+\.[0-9]+\.[0-9]+$'
has "id author" "$out" '^id author Silitho$'
eq "last line" "$(printf '%s\n' "$out" | tail -1)" "uciok"
eq "no option is listed twice" "$(printf '%s\n' "$out" | sed -n 's/^option name \(.*\) type .*/\1/p' | sort -f | uniq -di)" ""
# name | type, default and range from SPEC section 5
while IFS='|' read -r name rest; do
    eq "option $name" "$(printf '%s\n' "$out" | grep -F "option name $name type " | sed 's/.* type //')" "$rest"
done <<'T'
Hash|spin default 64 min 1 max 65536
Threads|spin default 1 min 1 max 256
Clear Hash|button
MultiPV|spin default 1 min 1 max 256
Ponder|check default false
Move Overhead|spin default 50 min 0 max 5000
UCI_Chess960|check default false
UCI_LimitStrength|check default false
UCI_Elo|spin default 2800 min 800 max 2800
OwnBook|check default false
MainBookFile|string default <empty>
GuideBookFile|string default <empty>
BookFilter|spin default 20 min 0 max 100
BookBestMove|check default false
SyzygyPath|string default <empty>
SyzygyProbeDepth|spin default 1 min 1 max 100
SyzygyProbeLimit|spin default 7 min 0 max 7
Syzygy50MoveRule|check default true
PersonalityFile|string default <empty>
NpsLimit|spin default 0 min 0 max 5000000
EvalBlur|spin default 0 min 0 max 5000000
SearchSkill|spin default 10 min 0 max 10
Selectivity|spin default 175 min 10 max 500
SlowMover|spin default 100 min 10 max 500
Contempt|spin default 0 min -500 max 500
RandomSeed|spin default 0 min 0 max 2147483647
Debug Log File|string default <empty>
T

section "UCI-16  only protocol lines in UCI mode"
out="$(uci "position startpos" "go depth 6")"
eq "other lines" "$(printf '%s\n' "$out" | grep -Evc '^(id |option |uciok|readyok|info |bestmove )')" "0"

section "UCI-02  isready"
has "readyok" "$(uci)" '^readyok$'

section "UCI-03  ucinewgame clears hash, history and killers"
py <<'P'
from uciclient import *
e = Engine()
n = []
for _ in range(2):
    e.send("ucinewgame")
    n.append(value(infos(e.go("startpos", "depth 10")[2])[-1], "nodes"))
check("same node count twice", n[0] == n[1], f"{n[0]}, {n[1]}")
e.quit()
P

section "UCI-04  position"
out="$(uci "position startpos moves e2e4 e7e5" d)"
has "startpos with moves" "$out" '^Fen: rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq '
out="$(uci "position fen 8/P6k/8/8/8/8/8/K7 w - - 0 1 moves a7a8q" d)"
has "fen with promotion" "$out" '^Fen: Q7/7k/8/8/8/8/8/K7 b '

section "UCI-10, UCI-11, OPT-02  setoption"
has "lower case name works" "$(uci "setoption name multipv value 2" "position startpos" "go depth 3")" 'multipv 2 '
out="$(uci "setoption name Threads value 100000")"
has "too large value is limited to 256" "$out" '^info string .*Threads.*256'
out="$(uci "setoption name BookFilter value -5")"
has "too small value is limited to 0" "$out" '^info string .*BookFilter.* 0$'
# numbers of any length are limited as well (since 0.3.71)
has "very large number: 256" "$(uci "setoption name Threads value 99999999999999999999999")" '^info string warning.*Threads.*256'
out="$(uci "setoption name Threads value 4" "setoption name Threads value -9999999999999999")"
has "very small number: 1" "$out" '^info string warning.*Threads.* 1$'
has "very large number for another option" "$(uci "setoption name MultiPV value 99999999999999999999999")" '^info string warning.*MultiPV'
for v in 12a 99999999999999999999999a; do
    has "$v is still no number (ERR-04)" "$(uci "setoption name Threads value $v")" '^info string error: invalid value for Threads'
done
hasnt "<empty> is no path" "$(uci "setoption name SyzygyPath value <empty>")" 'info string error'

section "MOD-01, MOD-06  start and quit"
py <<'P'
import time
from uciclient import *
e = Engine(std=False)
check("MOD-01: silent for 1 s after the start", e.wait(".", 1.0)[1] is None)
e.quit()
e = Engine()
e.send("position startpos"); e.send("go infinite"); time.sleep(0.3)
t = e.send("quit")
try:
    rc = e.p.wait(5)
except Exception:
    rc = None; e.p.kill()
ms = (time.perf_counter() - t) * 1000
check("MOD-06: quit during go infinite ends within 1 s with code 0", rc == 0 and ms <= 1000, f"code {rc}, {ms:.0f} ms")
P

section "MOD-03, MOD-04, MOD-05, MOD-07  modes"
out="$(con new uci)"
has "first input new shows the board" "$out" '^8 r n b q k b n r'
eq "uci from console mode" "$(printf '%s\n' "$out" | tail -1)" "uciok"
out="$(sice perft 3)"; rc=$?
eq "sice perft 3" "$rc $(nodes "$out")" "0 8902"
out="$(printf 'uci\nposition startpos\ngo depth 5\n' | sice)"; rc=$?
eq "exit code after end of input" "$rc" "0"
eq "all five depths, then bestmove" "$(printf '%s\n' "$out" | awk '/^info depth/{d[$3]=1} /^bestmove/{b=d[1]+d[2]+d[3]+d[4]+d[5]} END{print b}')" "5"
has "go infinite ends with bestmove" "$(uci "position startpos" "go infinite")" '^bestmove [a-h][1-8]'

finish
