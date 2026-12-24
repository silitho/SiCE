#!/bin/bash
# EXT-97 names of the openings: console, savegame, autosave, annotate (ME-357)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
NONE="No opening name for this game"
BERLIN="Opening: C65 Ruy Lopez: Berlin Defense"
lines() { printf '%s\n' "$1" | grep -E "^Opening: |^$NONE"; }
tag() { sed -n "s/^\[$2 \"\(.*\)\"\]\$/\1/p" "$1"; }

section "EXT-97  console"
out="$(con new force e4 e5 Nf3 Nc6 Bb5 Nf6 opening "savegame $TMP/a.pgn")"
eq "the example of the SPEC" "$(lines "$out" | tail -1)" "$BERLIN"
eq "savegame: ECO and Opening" "$(tag "$TMP/a.pgn" ECO) $(tag "$TMP/a.pgn" Opening)" "C65 Ruy Lopez: Berlin Defense"
eq "another order of the moves, same name" "$(lines "$(con new force Nf3 Nc6 e4 e5 Bb5 Nf6 opening)" | tail -1)" "$BERLIN"
eq "new, opening" "$(lines "$(con new opening)")" "$NONE"
out="$(con new force e4 e5 Nf3 Nc6 Bb5 Nf6)"
eq "a line for every change, without the command" "$(lines "$out" | wc -l | tr -d ' ')" 6
eq "every line comes after a board" "$(printf '%s\n' "$out" | awk '/^  a b c d e f g h/{b=1} /^Opening: /{if (!b) bad++; b=0} END{print bad+0}')" 0
A=(new force e4 e5 Nf3 Nc6 Bb5 Nf6)
out="$(con "${A[@]}" a4 h6 h4)"
eq "moves without a name: no further line" "$(lines "$out" | tail -1) $(lines "$out" | wc -l | tr -d ' ')" "$BERLIN 6"
eq "the last named position counts" "$(lines "$(con "${A[@]}" a4 h6 h4 opening)" | tail -1)" "$BERLIN"
eq "undo: the name of the position before" "$(lines "$(con "${A[@]}" undo)" | tail -1)" "Opening: C60 Ruy Lopez"
eq "a new game has no opening" "$(lines "$(con "${A[@]}" new opening)" | tail -1)" "$NONE"
eq "loadgame: the opening of the loaded game" "$(lines "$(con "loadgame $TMP/a.pgn" opening)" | tail -1)" "$BERLIN"
eq "a game from a FEN: the position counts" "$(lines "$(con "fen r1bqkbnr/pppp1ppp/2n5/1B2p3/4P3/5N2/PPPP1PPP/RNBQK2R b KQkq - 3 3" force Nf6 opening)" | tail -1)" "$BERLIN"
out="$(con "fen 4k3/8/8/8/8/8/4P3/4K3 w - - 0 1" force e4 opening "savegame $TMP/fen.pgn")"
eq "no named position" "$(lines "$out")" "$NONE"
hasnt "savegame without an opening: no tags" "$(cat "$TMP/fen.pgn")" '^\[(ECO|Opening) '
out="$(printf '%s\n' "fen bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w HFhf - 0 1" force e4 e5 opening "savegame $TMP/960.pgn" | sice --option UCI_Chess960=true 2>&1)"
eq "Chess960: no name" "$(lines "$out")" "$NONE"
hasnt "Chess960: no tags" "$(cat "$TMP/960.pgn")" '^\[(ECO|Opening) '
con "autosave $TMP/auto.pgn" new force f3 e5 g4 'Qh4#' > /dev/null
has "autosave: ECO" "$(cat "$TMP/auto.pgn" 2>/dev/null)" '^\[ECO "A00"\]$'
has "autosave: Opening" "$(cat "$TMP/auto.pgn" 2>/dev/null)" '^\[Opening "Barnes Opening: Fool.s Mate"\]$'

section "EXT-97  annotate"
py "$TMP" <<'P'
import subprocess, sys
from uciclient import *
T = sys.argv[1]; RUY = "1. e4 e5 2. Nf3 Nc6 3. Bb5 Nf6 4. a4 h6"
C65, BERLIN = "C65", "Ruy Lopez: Berlin Defense"
F960 = '[Variant "Chess960"]\n[SetUp "1"]\n[FEN "bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w HFhf - 0 1"]\n'
FEN = '[SetUp "1"]\n[FEN "4k3/8/8/8/8/8/4P3/4K3 w - - 0 1"]\n'
games = [                                                    # name, tags, moves, ECO and Opening afterwards, message
    ("no tags", "", RUY, C65, BERLIN, True),
    ("empty tags", '[ECO ""]\n[Opening ""]\n', RUY, C65, BERLIN, True),
    ("tags with ?", '[ECO "?"]\n[Opening "?? unknown"]\n', RUY, C65, BERLIN, True),
    ("own values stay", '[ECO "Z99"]\n[Opening "My line"]\n', RUY, "Z99", "My line", True),
    ("only ECO is given", '[ECO "Z99"]\n', RUY, "Z99", BERLIN, True),
    ("only Opening is given", '[Opening "My line"]\n', RUY, C65, "My line", True),
    ("Chess960", F960, "1. e4 e5", None, None, False),
    ("Chess960 from the normal start position", '[Variant "Chess960"]\n[SetUp "1"]\n[FEN "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w HAha - 0 1"]\n', RUY, None, None, False),
    ("no named position", FEN, "1. e4 Kd7", None, None, False),
]
open(T + "/g.pgn", "w").write("".join(f'[Event "{n}"]\n[Result "*"]\n{t}\n{m} *\n\n' for n, t, m, *_ in games))
r = subprocess.run([os.environ["SICE_ENGINE"], "--no-ini", "annotate", T + "/g.pgn", T + "/o.pgn", "time", "5"], capture_output=True, text=True, timeout=120)
log = [l.rstrip() for l in (r.stdout + r.stderr).splitlines()]
out = [g for g in re.split(r"(?=^\[Event )", open(T + "/o.pgn").read(), flags=re.M) if g.strip()]
check("exit code and all games", r.returncode == 0 and len(out) == len(games), (r.returncode, len(out)))
for i, (g, (name, _, _, eco, opening, message)) in enumerate(zip(out, games), 1):
    tags = re.findall(r'^\[(\w+) "(.*)"\]$', g, re.M); names = [t for t, _ in tags]
    got = [[v for t, v in tags if t == k] for k in ("ECO", "Opening")]
    check(f"{name}: tags", got == [[x] if x else [] for x in (eco, opening)], got)
    if eco: check(f"{name}: before Annotator", max(names.index("ECO"), names.index("Opening")) < names.index("Annotator"), names)
    at = [k for k, l in enumerate(log) if l.startswith(f"info string annotate: game {i} ECO ")]
    if message:
        check(f"{name}: message after the plies line with the own list", len(at) == 1 and log[at[0]].endswith(f" ECO {C65} {BERLIN}") and f" game {i} plies " in log[at[0] - 1], [log[k] for k in at])
    else: check(f"{name}: no message", not at, [log[k] for k in at])
P
finish
