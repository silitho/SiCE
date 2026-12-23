#!/bin/bash
# EXT-86 playerstyle: the style of a player from a PGN file, and makebook with a player filter (FR-176)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"
# game <file> <white> <black> <result> <moves> [more tags]
game() { { printf '[Event "t"]\n[White "%s"]\n[Black "%s"]\n[Result "%s"]\n' "$2" "$3" "$4"; [ $# -gt 5 ] && printf '%s\n' "${@:6}"; printf '\n%s %s\n\n' "$5" "$4"; } >> "$TMP/$1.pgn"; }
style() { OUT="$(sice playerstyle "$TMP/$1.pgn" "${@:2}" 2>&1)"; RC=$?; }
games() { printf '%s\n' "$OUT" | grep '^Games: '; }
game t "Tal, Mikhail" "Smyslov, Vassily" 1-0 "1. e4 e5"
game t "Smyslov, V" "Tal, M" 1/2-1/2 "1. d4 d5"
WANT="Games: 2 of 2 (skipped 0, bad moves 0), White 1, Black 1, won 1, drawn 1, lost 0"

section "EXT-86  names"
for n in "tal" "mikhail TAL" "Tal, M" "m. tal"; do
    # shellcheck disable=SC2086
    style t $n positions 0; eq "$n: exit code" "$RC" 0; eq "$n: games" "$(games)" "$WANT"
done
has "both spellings are named" "$OUT" '^Player: Tal, M(ikhail)? \(1\); Tal, M(ikhail)? \(1\)$'
for n in Ta M Kasparov; do style t $n positions 0; eq "$n: exit code" "$RC" 1; done
style t smyslov positions 0; eq "the other player: won, drawn, lost" "$(games)" "Games: 2 of 2 (skipped 0, bad moves 0), White 1, Black 1, won 0, drawn 1, lost 1"

section "EXT-86  arguments"
style t; eq "no player: exit code" "$RC" 2
style t tal depth x; eq "depth x: exit code" "$RC" 2
style t tal positions x; eq "positions x: exit code" "$RC" 2
sice playerstyle "$TMP/missing.pgn" tal > /dev/null 2>&1; eq "missing file: exit code" "$?" 1
for a in "depth 0" "depth 99" "positions 200000" "depth -3" "positions -5" "positions 99999999999999999999999" "depth -99999999999999999999999"; do
    # shellcheck disable=SC2086
    style t tal $a; eq "$a: nearest allowed value, exit code" "$RC" 0
done

section "EXT-86  games that do not count"
cp "$TMP/t.pgn" "$TMP/s.pgn"
game s "Tal, M" "X, Y" "*" "1. e4 e5"
game s "Tal, M" "X, Y" 1-0 "1. e4 e5" '[Variant "Crazyhouse"]'
game s "Tal, M" "X, Y" 1-0 "1. e4 e5" '[Variant "Standard"]'
game s "Tal, M" "X, Y" 1-0 ""
game s "Tal, M" "X, Y" 0-1 "1. e4 e5 2. Ke3 Nc6"
style s tal positions 0
eq "no result, variant and no moves are skipped, an illegal move only ends the game" "$(games)" "Games: 4 of 7 (skipped 3, bad moves 1), White 3, Black 1, won 2, drawn 1, lost 1"

section "EXT-86  style and profiles"
# In the test games White and Black get names in turn, so that player and opponents have different moves.
awk '/^\[Event /{n++} /^\[White /{print "[White \"" (n % 2 ? "Alpha, Anna" : "Beta, Bert") "\"]"; next} /^\[Black /{print "[Black \"" (n % 2 ? "Beta, Bert" : "Alpha, Anna") "\"]"; next} {print}' "$DATA/sice_selfplay.pgn" > "$TMP/p.pgn"
style p alpha positions 20 depth 2; first="$OUT"; eq "exit code" "$RC" 0
style p alpha positions 20 depth 2; eq "two calls: same output" "$([ "$OUT" = "$first" ] && echo yes)" yes
printf '%s\n' "$first" > "$TMP/out"
py "$TMP/p.pgn" "$TMP/out" "$PROJECT_DIR/profiles" <<'P'
import sys
from uciclient import *
own = dict.fromkeys("mxcg", 0); foe = dict(own); plies = []; res = {"w": 0, "d": 0, "l": 0}
for g in open(sys.argv[1]).read().split("[Event ")[1:]:
    white = '[White "Alpha' in g; r = re.search(r'\[Result "(.*?)"\]', g)[1]
    if r == "*": continue
    text = re.sub(r"\{.*?\}", "", g[g.index("\n\n"):])
    mv = [t for t in re.sub(r"\d+\.+", " ", text).split() if t not in ("1-0", "0-1", "1/2-1/2", "*")]
    plies.append(len(mv)); res["d" if r[1] == "/" else "w" if (r == "1-0") == white else "l"] += 1
    for i, m in enumerate(mv):
        s = own if (i % 2 == 0) == white else foe
        s["m"] += 1; s["x"] += "x" in m; s["c"] += m[-1] in "+#"
out = open(sys.argv[2]).read().split("\n")
row = {m[1]: (m[2], m[3]) for m in (re.match(r"^(\S.*?)  +([\d.]+|-)  *([\d.]+|-)$", l) for l in out) if m}
want = lambda k: (f"{100 * own[k] / own['m']:.1f}", f"{100 * foe[k] / foe['m']:.1f}")
near = lambda a, b: all(abs(float(x) - float(y)) < 0.11 for x, y in zip(a, b))
check("Captures per 100 moves as counted in the PGN", near(row.get("Captures per 100 moves", ("0", "0")), want("x")), (row.get("Captures per 100 moves"), want("x")))
check("Checks per 100 moves as counted in the PGN", near(row.get("Checks per 100 moves", ("0", "0")), want("c")), (row.get("Checks per 100 moves"), want("c")))
avg = sum(plies) / len(plies); check("Average game length counts all half moves", abs(float(row.get("Average game length (plies)", ("0", "0"))[0]) - avg) < 0.11, f"{avg:.1f}")
check("games won, drawn and lost", any(l.startswith("Games: ") and l.endswith(f"won {res['w']}, drawn {res['d']}, lost {res['l']}") for l in out), res)
check("14 lines of the fingerprint with player and opponents", len(row) == 14 and any(re.match(r"^\S.* player +opponents$", l) for l in out), len(row))
names = sorted(os.path.splitext(f)[0] for f in os.listdir(sys.argv[3]) if f.endswith(".txt"))
check("headline of the profiles", "Most similar profiles (same move as the player in 20 positions, depth 2)" in out)
top = [(int(m[1]), m[2], float(m[3])) for m in (re.match(r"^ *(\d)\. (\S+) +([\d.]+) %$", l) for l in out) if m]
check("five profiles, best first, equal ones in alphabetical order", [t[0] for t in top] == [1, 2, 3, 4, 5] and [(-t[2], t[1]) for t in top] == sorted((-t[2], t[1]) for t in top) and all(t[1] in names for t in top), top)
a = [float(m[1]) for m in (re.match(r"^Average of all profiles: ([\d.]+) %$", l) for l in out) if m]
check("average of all profiles, not above the best", a and a[0] <= top[0][2], a)
lead = [m for m in (re.match(r"^The lead over (\d+) of the other (\d+) profiles may be chance\.$", l) for l in out) if m]
check("the lead may be chance: k of the other profiles", lead and 0 < int(lead[0][1]) <= int(lead[0][2]), lead and lead[0][0])
prog = {m[1] for m in (re.match(r"^info string playerstyle: (\S+) (\d+)/(\d+)$", l) for l in out) if m}
check("a message for each profile", len(prog) == int(lead[0][2]) + 1 if lead else False, len(prog))

# the profile loaded before is valid again afterwards
FEN = "r2qr1k1/pp1n1pp1/2p2n1p/3pN3/1b1P4/2NBP3/PPQ2PPP/R4RK1 w - - 0 13"
plain = Engine(); base = evaluate(plain, FEN); plain.quit()
e = Engine({"PersonalityFile": os.path.join(sys.argv[3], "tal.txt")}); before = evaluate(e, FEN)
e.send(f"playerstyle {sys.argv[1]} alpha positions 5 depth 1"); _, l, _ = e.wait("^Average of all profiles", 60); e.ready()
check("UCI: the command works there too", l); after = evaluate(e, FEN)
check("the loaded profile is valid again afterwards", before == after and before != base, (before.get("stm"), after.get("stm"), base.get("stm")))
e.quit()
P
has "console" "$(con "playerstyle $TMP/t.pgn tal positions 0")" '^Games: 2 of 2 '
style p alpha positions 20 depth 1; one="$OUT"
for d in 0 -3 -99999999999999999999999; do style p alpha positions 20 depth $d; eq "depth $d: same output as depth 1" "$([ "$OUT" = "$one" ] && echo yes)" yes; done
style p alpha positions 0; zero="$OUT"
for n in -5 -99999999999999999999999; do style p alpha positions $n; eq "positions $n: same output as positions 0" "$([ "$OUT" = "$zero" ] && echo yes)" yes; done
style p alpha positions 0; hasnt "positions 0: no profiles" "$OUT" 'similar profiles|info string playerstyle'

section "EXT-86  makebook with player"
moves() { con "setoption name MainBookFile value $TMP/$1.bin" "${@:2}" book | grep ' weight ' | awk '{print $2}' | sort | tr '\n' ' '; }
out="$(sice makebook "$TMP/t.pgn" "$TMP/b.bin" min 1 player Tal 2>&1)"; eq "exit code" "$?" 0
eq "start position: only the move of Tal" "$(moves b)" "e2e4 "
eq "after 1. d4: the answer of Tal" "$(moves b force d4)" "d7d5 "
eq "after 1. e4: nothing" "$(moves b force e4)" ""
sice makebook "$TMP/t.pgn" "$TMP/c.bin" min 1 side black player Tal > /dev/null 2>&1
eq "side black: the start position is missing" "$(moves c)" ""; eq "side black: the answer is there" "$(moves c force d4)" "d7d5 "
game n "A, B" "C, D" 1-0 "1. c4 c5"; cat "$TMP/t.pgn" >> "$TMP/n.pgn"
has "games without the player count as skipped" "$(sice makebook "$TMP/n.pgn" "$TMP/n.bin" min 1 player Tal 2>&1)" 'skipped 1'
finish
