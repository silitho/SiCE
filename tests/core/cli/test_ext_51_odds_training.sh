#!/bin/bash
# EXT-51 odds games and training mode
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-51  new odds"
while IFS='|' read -r p f c; do
    out="$(con "new odds $p")"
    has "$p: position" "$out" "^Fen: $f\$"
    has "$p: contempt +$c" "$out" "^Odds game: SiCE plays Black without the .*, contempt \\+$c"
done <<'T'
queen|rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1|150
rook|1nbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQk - 0 1|100
knight|r1bqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1|60
pawn|rnbqkbnr/ppppp1pp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1|20
T
has "unknown piece" "$(con "new odds king")" '^Unknown odds piece: '
eq "new ends the odds game" "$(con "new odds queen" new fen | tail -1)" "$STARTFEN"
section "EXT-51  train"
py <<'P'
from uciclient import *
e = Engine(args=("--option", "RandomSeed=1"), std=False)   # the answer to e4 is random otherwise
e.send("new odds knight"); e.send("level depth 6")
e.send("e4"); _, l, _ = e.wait("^SiCE plays", 15); check("SiCE answers e4", l is not None)
e.send("train on ms 400")   # not earlier: its search would change the answer to e4
e.wait("^Side to move", 3); e.send("fen"); before = e.wait("^[^ ]*/[^ ]* w ", 5)[1]
e.send("Ba6"); _, l, _ = e.wait("^(Training: this move loses about|SiCE plays)", 15)
check("Ba6 is reported and not answered", l is not None and l.startswith("Training:"), l)
e.send("undo"); e.wait("^Side to move", 5); e.send("fen"); after = e.wait("^[^ ]*/[^ ]* w ", 5)[1]
check("undo gives the position before Ba6", before is not None and before == after, after)
e.quit()
P
finish
