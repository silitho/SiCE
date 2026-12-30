#!/bin/bash
# EXT-99 explain, why and hint in German (option Language, FR-193), compared with the English answers
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
M1="6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1"; STALE="7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"
DE="setoption name Language value German"

section "EXT-99  the option"
eq "listed by uci" "$(uci | grep '^option name Language ')" "option name Language type combo default English var English var German"
eq "English is the default" "$(uci "position fen $M1" explain | grep 'without a search')" "$(uci "setoption name Language value English" "position fen $M1" explain | grep 'without a search')"
has "an unknown language changes nothing" "$(con "setoption name Language value French" "fen $M1" "hint 1")" '^Theme: mate in 1$'
has "back to English" "$(con "$DE" "fen $M1" "hint 1" "setoption name Language value English" "hint 1")" '^Theme: mate in 1$'
d="$(mktemp -d)"; echo "Language = German" > "$d/de.ini"
has "from a start file" "$(printf '%s\n' "fen $M1" explain quit | "$SICE_ENGINE" --config "$d/de.ini" 2>&1)" '^Weiß hat entscheidenden Vorteil'
rm -r "$d"

section "EXT-99  examples of the SPEC"
eq "start position" "$(sice --option Language=German explain 2>&1 | head -2)" "Die Stellung ist ungefähr ausgeglichen (+0.14 ohne Suche).
Kein Teil der Bewertung sticht hervor."
out="$(sice --option Language=German explain "$M1" 2>&1)"
has "a rook up: verdict" "$out" '^Weiß hat entscheidenden Vorteil \(\+[0-9]+\.[0-9]{2} ohne Suche\)\.$'; has "a rook up: material" "$out" '^Weiß hat einen Turm mehr \('
has "short search: mate" "$out" '^Eine kurze Suche findet ein Matt: Weiß setzt in 1 Zug matt\.$'
out="$(sice --option Language=German explain "r2qk2r/pb3pp1/1p1bp3/3pN2p/8/4P2P/PP2BPP1/R1BQ1RK1 b kq - 0 15" 2>&1)"
has "short search: other verdict" "$out" '^Eine kurze Suche sieht es anders: (Die Stellung ist ungefähr ausgeglichen|Schwarz steht (etwas )?besser) \([+-][0-9.]+\)\.$'
has "a sentence after the colon starts with a capital" "$out" '^Schwarz hat die stärkeren Drohungen: Der weiße Springer auf e5 ist angegriffen und ungedeckt \('
eq "hint 1 to 3" "$(con "$DE" "fen $M1" "hint 1" "hint 2" "hint 3" | grep -E '^(Thema|Figur|Tipp): ')" "Thema: Matt in 1
Figur: Turm auf a1
Tipp: Ra8# (a1a8), Wert #1"
has "hint with score and depth" "$(con "$DE" "level depth 4" new hint)" '^Tipp: [A-Za-z0-9+#=-]+ \([a-h1-8]+\), Wert [+-][0-9]+\.[0-9]{2}, Tiefe [0-9]+$'
has "book move" "$(con "setoption name MainBookFile value $DATA/book_e4.bin" "setoption name OwnBook value true" "$DE" new hint)" '^Tipp: e4 \(e2e4, Buch\)$'
for c in explain hint; do has "$c after stalemate" "$(con "$DE" "fen $STALE" $c)" '^Ergebnis: 1/2-1/2 \(Patt\)$'; done
has "explain after mate" "$(sice --option Language=German explain "R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1" 2>&1)" '^Ergebnis: 1-0 \(Weiß setzt matt\)$'
for c in "explain x" "hint 4" why; do has "$c: usage" "$(con "$DE" new "$c")" "^Aufruf: ${c%% *}"; done
has "usage in UCI" "$(uci "$DE" "explain x")" '^info string error: Aufruf: explain'
has "other output stays English" "$(con "$DE" "level depth 4" new threat)" '^Threat: '

section "EXT-99  why"
G=("level depth 8" new force e4 e5 Qh5)
en="$(con "${G[@]}" why)"; out="$(con "$DE" "${G[@]}" why)"
best="$(printf '%s\n' "$en" | sed -nE 's/^Best: ([A-Za-z0-9+#=-]+) .*/\1/p')"    # which move is best depends on the version
ok "English names a best move ($best)" test -n "$best"
has "best move as in English" "$out" "^Bester Zug: $best "'[+-][0-9]+\.[0-9]{2}, Qh5: [+-][0-9]+\.[0-9]{2} \(aus Sicht der Seite am Zug\)$'
NAME="(Material|Feldtabellen|Beweglichkeit|Königssicherheit|Bauernstruktur|Freibauern|Tempo|Drohungen|Raum|Figuren|Hilfe zum Mattsetzen|Komplexität)"
has "terms" "$out" "^Unterschied am Ende beider Varianten: $NAME [+-][0-9.]+(, $NAME [+-][0-9.]+){0,5}\$"
nums() { grep -E "$1" | grep -oE '[+-][0-9]+\.[0-9]{2}'; }
eq "same values as in English" "$(echo $(printf '%s\n' "$out" | nums '^(Bester Zug|Unterschied)'))" "$(echo $(printf '%s\n' "$en" | nums '^(Best|Difference)'))"
has "the best move itself" "$(con "$DE" "fen $M1" "why Ra8")" '^Ra8#? ist der beste Zug, den SiCE findet\.$'
two=""; for m in Ra8 Rb8; do two="$two$(con "$DE" "fen 6k1/5ppp/8/8/8/8/5PPP/RR4K1 w - - 0 1" "why $m")
"; done
has "nothing better" "$two" '^SiCE findet nichts Besseres als R[ab]8#?\.$'
KE8="3q4/3bkrQB/p1r1pP2/1p1p4/5P2/P1P1B3/1P4P1/R3K2R b KQ - 0 25"
has "mated" "$(con "$DE" "level depth 10" "fen $KE8" "why Ke8")" '^Nach Ke8 folgt Matt in 2: Q[A-Za-z0-9+]+ Rf8 Bg6#$'
has "mate at once" "$(con "$DE" "fen $M1" "why h3")" '^Ra8# setzt sofort matt\.$'
has "illegal move" "$(con "$DE" new "why Ke3")" '^Unzulässiger Zug: Ke3$'

section "EXT-99  both languages say the same"
py "$DATA/wac.epd" "$DATA/test_positions.epd" <<'P'
import sys
from uciclient import *
THEMES = dict(l.split("|") for l in """there is only one legal move|es gibt nur einen legalen Zug
delay the mate|das Matt hinauszögern
answer the check|das Schach abwehren
promote a pawn|einen Bauern umwandeln
bring the king into safety|den König in Sicherheit bringen
recapture|zurückschlagen
win material|Material gewinnen
stop a mate threat|eine Mattdrohung abwehren
threaten mate|Matt drohen
a sacrifice|ein Opfer
a discovered attack|ein Abzugsangriff
a double attack|ein Doppelangriff
pin a piece|eine Figur fesseln
win material by force|zwangsläufig Material gewinnen
an exchange|ein Abtausch
a capture|ein Schlagzug
give check|Schach geben
meet a threat to your material|eine Drohung gegen dein Material abwehren
advance a passed pawn|einen Freibauern vorrücken
a pawn break|ein Bauernhebel
fight for the centre|um das Zentrum kämpfen
develop a piece|eine Figur entwickeln
use an open file|eine offene Linie nutzen
activate the king|den König aktivieren
improve your position|deine Stellung verbessern""".split("\n"))
PIECES = dict(pawn="Bauer", knight="Springer", bishop="Läufer", rook="Turm", queen="Dame", king="König")
ENGLISH = re.compile(r"\b(the|is|are|has|have|on|and|with|better|side|pieces?|pawns?|squares?|king|knight|bishop|rook|queen|white|black|file|rank|for|no|up)\b", re.I)
fens = [" ".join(l.split()[:4]) + " 0 20" for p in sys.argv[1:] for l in open(p) if re.match(r"^\S+/\S+ [wb] ", l)]
fens += ["k7/8/8/3b4/8/8/8/K2BB3 w - - 0 1", "4k3/8/8/8/8/8/4r3/4K3 w - - 0 1", "k7/8/8/8/8/8/8/K2BN3 w - - 0 1", "k7/8/8/8/8/8/8/K3R3 w - - 0 1", "4k3/8/8/3p4/3P4/8/8/4K3 w - - 0 1"]
en, de = Engine(), Engine({"Language": "German"})
def ask(e, fen):
    e.send("position fen " + fen); e.send("explain"); e.send("isready"); return e.wait("^readyok", 20)[2]
def facts(l):
    """values, squares and sides of a sentence; the order of the words differs"""
    side = ["w" if x[0] in "wW" else "b" for x in re.findall(r"\b(?:[Ww]hite|[Bb]lack|[Ww]eiß|[Ss]chwarz)", l)]
    return sorted(re.findall(r"[+-]\d+\.\d\d|\b[a-h][1-8]\b|\d+/64", l)), sorted(side)
bad = {"lines": [], "facts": [], "english": []}; n = 0
for f in fens:
    a, b = ask(en, f), ask(de, f)
    if len(a) != len(b): bad["lines"].append((f, a, b)); continue
    for x, y in zip(a, b):
        n += 1
        if facts(x) != facts(y): bad["facts"].append((x, y))
        if ENGLISH.search(y): bad["english"].append(y)
en.quit(); de.quit()
check(f"explain: as many lines ({len(fens)} positions)", len(fens) > 300 and not bad["lines"], bad["lines"][:1] or "")
check(f"explain: same values, squares and sides ({n} lines)", n > 1000 and not bad["facts"], bad["facts"][:2] or "")
check("explain: no English words", not bad["english"], bad["english"][:3] or "")

cs = [Engine(std=False, args=("--option", "RandomSeed=1", "--option", "Language=" + l)) for l in ("English", "German")]
for c in cs: c.send("level depth 4")
wrong = []; seen = set()
def hint(c, k):
    c.send(f"hint {k}"); return c.wait("^(Theme|Thema|Piece|Figur|Hint|Tipp): ", 60)[1] or ""
for f in fens[:150]:
    for c in cs: c.send("fen " + f)
    a, b = ([hint(c, k) for k in (1, 2, 3)] for c in cs)
    t = a[0][7:]; seen.add(re.sub(r"\d+", "n", t))
    p = re.match(r"^Piece: (\w+) on (\w\d)$", a[1])
    want = ["Thema: " + (THEMES.get(t) or t.replace("mate in", "Matt in")), p and f"Figur: {PIECES[p[1]]} auf {p[2]}",
            a[2].replace("Hint:", "Tipp:").replace(" score ", " Wert ").replace(" depth ", " Tiefe ")]
    if b != want: wrong.append((f, b, want))
for c in cs: c.quit()
check(f"hint 1 to 3 translated ({len(seen)} different themes)", len(seen) >= 8 and not wrong, wrong[:2] or "")
P
finish
