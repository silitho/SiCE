#!/bin/bash
# EXT-90 Adapt Between Games, StrengthFile: the strength changes from game to game (FR-181)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
W="4k3/8/8/8/8/8/PPPP4/QQQ1K3 w - - 0"; L="qqq1k3/pppp4/8/8/8/8/8/4K3 w - - 0"; EVEN="4k3/pppp4/8/8/8/8/PPPP4/4K3 w - - 0"
cd "$TMP" || exit 1
F="$TMP/f.lrn"
# s <elo> <lines> : UCI session with the option and the file $F
s() { local e="$1"; shift; printf '%s\n' uci "setoption name Threads value 1" "setoption name RandomSeed value 1" "setoption name StrengthFile value $F" "setoption name UCI_Elo value $e" \
    "setoption name UCI_LimitStrength value true" "setoption name Adapt Between Games value true" ucinewgame isready "$@" > "$TMP/in"; play; }
# sends the lines one after the other and waits for each bestmove
play() { python3 - "$ENGINE" "$TMP/in" <<'P'
import subprocess, sys
p = subprocess.Popen([sys.argv[1], "--no-ini"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1); eof = False
for l in open(sys.argv[2]).read().split("\n"):
    if l == "EOF": eof = True; break
    if not l: continue
    p.stdin.write(l + "\n"); p.stdin.flush()
    if l.startswith("go") and "ponder" not in l or l in ("stop", "ponderhit"):
        for o in p.stdout:
            print(o, end="")
            if o.startswith("bestmove"): break
if not eof: p.stdin.write("quit\n")
try: p.stdin.close()
except OSError: pass
print(p.stdout.read(), end=""); p.wait(10)
P
}
g() { local i; for ((i = ${3:-1}; i <= $2; i++)); do echo "position fen $1 $i"; echo "${4:-go movetime 50}"; done; }
run() { local e="$1" a; shift; a=(); while IFS= read -r l; do a+=("$l"); done <<< "$*"; s "$e" "${a[@]}"; }
msg() { printf '%s\n' "$1" | grep 'strength between games:' | sed -E 's/^(info string |# )?strength between games: //'; }
none() { eq "$1: no message" "$(msg "$2")" ""; ok "$1: no file" test ! -e "$F"; rm -f "$F"; }

section "EXT-90  options, switched off"
out="$(uci)"; has "Adapt Between Games" "$out" '^option name Adapt Between Games type check default false$'; has "StrengthFile" "$out" '^option name StrengthFile type string default sice-strength\.lrn$'
none "option off" "$(uci "setoption name UCI_LimitStrength value true" "setoption name UCI_Elo value 1500" "setoption name StrengthFile value $F" ucinewgame "position fen $W 1" "go movetime 50")"
ok "no default file either" test ! -e "$TMP/sice-strength.lrn"

section "EXT-90  UCI"
out="$(run 1500 "$(g "$W" 5)
ucinewgame
isready")"
has "won: message" "$out" '^info string strength between games: SiCE won, next game elo 1450 \(UCI_Elo 1500, games 1\)$'; eq "won: file" "$(cat "$F")" "1500 1450 1"
eq "won: message once" "$(msg "$out" | wc -l | tr -d ' ')" 1
out="$(run 1500 "$(g "$W" 5)")"; eq "next session goes on from the file, quit ends the game" "$(msg "$out")" "SiCE won, next game elo 1400 (UCI_Elo 1500, games 2)"
out="$(run 1500 "$(g "$L" 5)
EOF")"; eq "lost, end of input ends the game" "$(msg "$out")" "SiCE lost, next game elo 1450 (UCI_Elo 1500, games 3)"
eq "file" "$(cat "$F")" "1500 1450 3"
out="$(run 1800 "$(g "$L" 5)")"; eq "another UCI_Elo starts there" "$(msg "$out")" "SiCE lost, next game elo 1850 (UCI_Elo 1800, games 1)"
echo "nonsense here" > "$F"; out="$(run 1500 "$(g "$L" 5)")"; eq "unreadable file: starts at UCI_Elo" "$(msg "$out")" "SiCE lost, next game elo 1550 (UCI_Elo 1500, games 1)"
rm -f "$F"; out="$(run 1500 "$(g "$W" 5)
ucinewgame
$(g "$W" 5)
ucinewgame
$(g "$L" 5)
ucinewgame")"
eq "three games in one session" "$(msg "$out")" "SiCE won, next game elo 1450 (UCI_Elo 1500, games 1)
SiCE won, next game elo 1400 (UCI_Elo 1500, games 2)
SiCE lost, next game elo 1450 (UCI_Elo 1500, games 3)"
rm -f "$F"; eq "not below 800" "$(msg "$(run 800 "$(g "$W" 5)")")" "SiCE won, next game elo 800 (UCI_Elo 800, games 1)"
echo "2790 2790 4" > "$F"; eq "not above 2800" "$(msg "$(run 2790 "$(g "$L" 5)")")" "SiCE lost, next game elo 2800 (UCI_Elo 2790, games 5)"
rm -f "$F"

section "EXT-90  UCI, not counted"
none "only 4 moves" "$(run 1500 "$(g "$W" 4)")"
none "go depth" "$(run 1500 "$(g "$W" 5 1 "go depth 4")")"
none "the same move number five times" "$(run 1500 "$(for _ in 1 2 3 4 5; do g "$W" 1; done)")"
none "moves for both sides" "$(run 1500 "$(g "$W" 3)
$(g "${W/ w / b }" 5 4)")"
none "even position" "$(run 1500 "$(g "$EVEN" 5)")"
none "UCI_AnalyseMode" "$(run 1500 "setoption name UCI_AnalyseMode value true
$(g "$W" 5)")"
none "UCI_LimitStrength off" "$(run 1500 "setoption name UCI_LimitStrength value false
$(g "$W" 5)")"
has "clock instead of movetime counts" "$(run 1500 "$(g "$W" 5 1 "go wtime 2000 btime 2000")")" 'SiCE won, next game elo 1450'; rm -f "$F"

section "EXT-90  XBoard"
xb() { { printf '%s\n' xboard "protover 2" "option StrengthFile=$F" "option UCI_Elo=1500" "option UCI_LimitStrength=1" "option Adapt Between Games=1" new "st 1" "usermove e2e4"; sleep 2.5; printf '%s\n' "$@" quit; } | sice 2>&1; }
out="$(xb "result 1-0 {x}" "result 1-0 {x}")"
eq "result 1-0 twice: one message" "$(printf '%s\n' "$out" | grep 'strength between')" "# strength between games: SiCE lost, next game elo 1550 (UCI_Elo 1500, games 1)"
rm -f "$F"; eq "result 0-1" "$(msg "$(xb "result 0-1 {x}")")" "SiCE won, next game elo 1450 (UCI_Elo 1500, games 1)"
rm -f "$F"; eq "result 1/2-1/2" "$(msg "$(xb "result 1/2-1/2 {x}")")" "SiCE drew, next game elo 1500 (UCI_Elo 1500, games 1)"
rm -f "$F"; none "result *" "$(xb "result * {x}")"

section "EXT-90  console"
c() { printf '%s\n' "$@" | sice --option "StrengthFile=$F" --option UCI_Elo=1500 --option UCI_LimitStrength=true --option "Adapt Between Games=true" --option "Can resign=true" --option "Resign threshold=100" 2>&1; }
M="fen 6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1"
out="$(c "$M" a1a8)"; has "the opponent mates: message without prefix" "$out" '^strength between games: SiCE lost, next game elo 1550 \(UCI_Elo 1500, games 1\)$'; eq "file" "$(cat "$F")" "1500 1550 1"
rm -f "$F"; eq "SiCE mates" "$(msg "$(c "level depth 6" "fen k7/8/1K6/8/8/8/8/7R w - - 0 1" go)")" "SiCE won, next game elo 1450 (UCI_Elo 1500, games 1)"
rm -f "$F"; eq "stalemate" "$(msg "$(c "fen 7k/8/6K1/8/8/8/8/5Q2 w - - 0 1" f1f7)")" "SiCE drew, next game elo 1500 (UCI_Elo 1500, games 1)"
rm -f "$F"; eq "SiCE resigns" "$(msg "$(c "level depth 6" "fen rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" e2e4 d2d4 g1f3 b1c3 f1e2)")" "SiCE lost, next game elo 1550 (UCI_Elo 1500, games 1)"
rm -f "$F"; none "force" "$(c force "$M" force a1a8)"

section "EXT-90  the adapted strength is used"
echo "1500 1350 4" > "$F"; c "level depth 1" new e2e4 "savegame $TMP/g.pgn" > /dev/null
has "SiCEElo in the PGN is the adapted Elo" "$(cat "$TMP/g.pgn")" '^\[SiCEElo "1350"\]$'

section "EXT-90  together with Adaptive Strength"
echo "1500 1350 4" > "$F"
out="$(run 1500 "setoption name Adaptive Strength value true
$(g "$W" 6)
ucinewgame
$(g "$W" 2)")"
adaptive() { printf '%s\n' "$out" | sed -nE 's/^info string adaptive strength: score -?[0-9]+ (elo [0-9]+ \(offset [+-]?[0-9]+\))$/\1/p'; }
eq "the offset counts from the adapted Elo" "$(adaptive | sed -n 1,2p)" "elo 1300 (offset -50)
elo 1250 (offset -100)"
eq "the next game starts at its adapted Elo with offset 0" "$(adaptive | tail -1)" "elo 1250 (offset -50)"
eq "the step between games ignores the offset" "$(msg "$out" | head -1)" "SiCE won, next game elo 1300 (UCI_Elo 1500, games 5)"
rm -f "$F"
finish
