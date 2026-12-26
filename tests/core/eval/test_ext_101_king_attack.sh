#!/bin/bash
# EXT-101 king attack: further units, own weights for middlegame, endgame and attacks without a queen (ME-342)
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-101  parameters"
hasnt "uci does not list them" "$(uci uci)" "name KA_"
ALL=""
while read -r n lo hi; do
    ALL="$ALL,$n"
    hasnt "$n: $lo and $hi are accepted" "$(uci "setoption name $n value $lo" "setoption name $n value $hi")" "warning|error"
    has "$n: $((lo - 1)) is out of range" "$(uci "setoption name $n value $((lo - 1))")" "warning: $n out of range"
    has "$n: $((hi + 1)) is out of range" "$(uci "setoption name $n value $((hi + 1))")" "warning: $n out of range"
done <<'L'
KA_CHK_N 0 100
KA_CHK_B 0 100
KA_CHK_R 0 100
KA_CHK_Q 0 100
KA_CHK2 0 100
KA_CHKW 0 100
KA_UNSAFE -50 50
KA_MANY 0 50
KA_FLANK 0 20
KA_FLDEF -20 0
KA_NDEF 0 50
KA_OPEN 0 20
KA_WALK 0 50
KA_NOQ 0 100
KA_MG 0 300
KA_EG 0 300
L
TUNER="${SICE_TUNER:-$(dirname "$ENGINE")/tuner}"
if [ -x "$TUNER" ]; then
    printf '%s\n' 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 4 4 c9 "1-0";' '2rr3k/pp3pp1/1nnqbN1p/3pN3/2pP4/2P3Q1/PPB4P/R4RK1 w - - 0 1 c9 "1/2-1/2";' > "$TMP/r.epd"
    "$TUNER" --data "$TMP/r.epd" --out "$TMP/r.txt" --iterations 1 --params "${ALL#,}" > "$TMP/log" 2>&1
    eq "tuner --params: exit code" "$?" 0
    eq "tuner --params: the profile has all sixteen" "$(grep -c ' KA_' "$TMP/r.txt")" 16
else skip "tuner --params: no tuner next to the program"; fi

section "EXT-101  evaluation"
py <<'P'
from uciclient import *
STD = dict(KA_CHK_N=27, KA_CHK_B=10, KA_CHK_R=24, KA_CHK_Q=20, KA_CHK2=17, KA_CHKW=22, KA_UNSAFE=-3, KA_MANY=6, KA_FLANK=4,
           KA_FLDEF=-2, KA_NDEF=11, KA_OPEN=2, KA_WALK=8, KA_NOQ=78, KA_MG=126, KA_EG=0)
UNITS = [k for k in STD if k not in ("KA_NOQ", "KA_MG", "KA_EG")]
RODENT = [f"{p}_{x}" for p in "NBRQ" for x in ("ATT1", "ATT2", "CHK")] + ["Q_CONTACT"]
DEPENDENT = ("King safety", "Complexity", "Total", "white", "stm", "scale")
e = Engine(); now = {}
def put(**v):
    for k, x in v.items():
        if now.get(k) != x: e.option(k, x); now[k] = x
def king(f): return evaluate(e, f)["King safety"][:2]
fens = wac(150) + [mirror(f) for f in wac(30)]
noqueen = [f for f in fens if "q" not in f.split()[0].lower()] + ["r4rk1/ppp2ppp/8/8/3N4/3B4/PPP2PPP/R3R1K1 w - - 0 1",
           "6k1/5p1p/5Np1/8/8/7R/5PPP/6K1 w - - 0 1", "2r3k1/5ppp/8/4N3/2B5/8/5PPP/3R2K1 w - - 0 1"]

default = [evaluate(e, f) for f in fens]
put(**STD); check("standard values", [evaluate(e, f) for f in fens] == default)
bad = [f for f, t in zip(fens, default) if evaluate(e, mirror(f))["stm"] != t["stm"]]
check("symmetric in mirrored positions (EVL-04)", not bad, str(bad[:3]))

def rest(t): return {k: v for k, v in t.items() if k not in DEPENDENT}
put(**{k: 0 for k in UNITS}, KA_MG=300, KA_EG=300)
other = [evaluate(e, f) for f in fens]
check("they change only King safety and what depends on it", [rest(t) for t in other] == [rest(t) for t in default] and other != default)
put(**STD)

e.option("OwnAttack", 0); e.option("OppAttack", 0); off = [king(f) for f in fens]; offn = [king(f) for f in noqueen]
e.option("OwnAttack", 100); e.option("OppAttack", 100)
put(KA_MG=0); check("KA_MG 0 and KA_EG 0: as without attack weights", [king(f) for f in fens] == off)
put(KA_EG=100); t = [king(f) for f in fens]
check("KA_EG alone changes the endgame value only", [x[0] for x in t] == [x[0] for x in off] and [x[1] for x in t] != [x[1] for x in off])
put(**STD)
put(KA_NOQ=0); check("KA_NOQ 0: no attack without a queen", [king(f) for f in noqueen] == offn)
put(KA_NOQ=100); check("KA_NOQ 100: an attack counts without a queen", any(king(f)[0] > o[0] for f, o in zip(noqueen, offn)))

# One unit at a time. The other units are 0, KA_FLANK 20 only lifts the sum above the flat start of the danger table.
# Only White attacks: it is to move, so OppAttack 0 switches Black's attack off.
e.option("OppAttack", 0)
def effect(fen, name, value=None):
    put(**{**dict.fromkeys(UNITS + RODENT, 0), "KA_FLANK": 20, "KA_NOQ": 100, "KA_MG": 300, "KA_EG": 0})
    a = king(fen)[0]; put(**{name: value or 50}); return king(fen)[0] - a
def case(text, name, yes, no, value=None):
    a, b = effect(yes, name, value), effect(no, name, value)
    check(f"{name}: {text}", (a > 0 if (value or 1) > 0 else a < 0) and b == 0, f"{a} and {b}")
K = "/8/8/8/6K1 w - - 0 1"
case("safe knight check", "KA_CHK_N", "6k1/5ppp/8/3N4" + K, "6k1/5ppp/8/N7" + K)
case("safe bishop check", "KA_CHK_B", "6k1/8/8/8/8/3B4/8/6K1 w - - 0 1", "6k1/8/8/8/8/2B5/8/6K1 w - - 0 1")
case("safe rook check", "KA_CHK_R", "6k1/5ppp/8/8/8/8/8/3R2K1 w - - 0 1", "1r3rk1/5ppp/8/8/8/8/8/3R2K1 w - - 0 1")
case("safe queen check", "KA_CHK_Q", "6k1/5ppp/8/8/8/8/8/3Q2K1 w - - 0 1", "3r2k1/4bppp/8/8/8/8/8/3Q2K1 w - - 0 1")
case("a second safe square of the rook", "KA_CHK2", "6k1/8/8/8/3R4/8/8/K7 w - - 0 1", "6k1/5ppp/8/8/8/8/8/3R2K1 w - - 0 1")
case("no knight defends the king", "KA_NDEF", "6k1/5ppp/8/8/8/8/8/3Q2K1 w - - 0 1", "6k1/3n1ppp/8/8/8/8/8/3Q2K1 w - - 0 1")
case("the king has left its first rank, with a queen", "KA_WALK", "8/8/5k2/8/8/8/8/3Q2K1 w - - 0 1", "8/8/5k2/8/8/8/8/3R2K1 w - - 0 1")
case("lines to the king, with a queen", "KA_OPEN", "6k1/8/8/8/8/8/8/3Q2K1 w - - 0 1", "6k1/8/8/8/8/8/8/3R2K1 w - - 0 1", 20)
case("defended squares on the wing reduce the attack", "KA_FLDEF", "6k1/5ppp/8/8/8/8/8/3Q2K1 w - - 0 1", "6k1/5ppp/8/8/8/8/8/6K1 w - - 0 1", -5)
e.quit()
P
finish
