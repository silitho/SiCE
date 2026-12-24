#!/bin/bash
# EXT-82 console command book: the book moves of the current position (FR-164)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
START="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
MAIN="$PROJECT_DIR/tests/data/book_e4_a3.bin"; GUIDE="$PROJECT_DIR/tests/data/book_e4.bin"
o() { local a=(); while [ "$1" != -- ]; do a+=(--option "$1"); shift; done; shift; printf '%s\n' "$@" | sice "${a[@]}" 2>&1; }
NOT='^SiCE does not use the book here: '
# makes a book for the start position: move,weight ... in this order
book() {
    python3 - "$TMP/$1.bin" "${@:2}" <<'P'
import struct, sys
with open(sys.argv[1], "wb") as f:
    for a in sys.argv[2:]:
        m, w = a.split(","); s = [ord(m[0]) - 97, int(m[1]) - 1, ord(m[2]) - 97, int(m[3]) - 1]
        f.write(struct.pack(">QHHI", 0x463b96181691fc9c, s[2] | s[3] << 3 | s[0] << 6 | s[1] << 9, int(w), 0))
P
}

section "EXT-82  no book, arguments"
has "without a book" "$(con book)" '^No book open\. Set one with: setoption name MainBookFile value <file>$'
has "with an argument: usage" "$(con "book x")" '^Usage: book'

section "EXT-82  list"
out="$(o "MainBookFile=$MAIN" -- book)"
has "header with the file" "$out" "^Main book: .*book_e4_a3\\.bin\$"
eq "moves, heaviest first" "$(printf '%s\n' "$out" | grep ' weight ' | tr -s ' ')" " e4 e2e4 weight 90 90%
 a3 a2a3 weight 10 10%"
eq "OwnBook false: last line with the reason" "$(printf '%s\n' "$out" | tail -1)" "SiCE does not use the book here: OwnBook is off"
hasnt "OwnBook true: no such line" "$(o "MainBookFile=$MAIN" OwnBook=true -- book)" "$NOT"
out="$(o "MainBookFile=$MAIN" "GuideBookFile=$GUIDE" OwnBook=true -- book)"
eq "guide book before main book" "$(printf '%s\n' "$out" | grep -oE '^(Guide|Main) book: ' | tr -d '\n')" "Guide book: Main book: "
has "share within each book" "$(printf '%s\n' "$out" | sed -n '/^Guide/,/^Main/p' | tr -s ' ')" '^ e4 e2e4 weight [0-9]+ 100%$'
has "only a guide book" "$(o "GuideBookFile=$GUIDE" -- book)" '^Guide book: '
book ties d2d4,5 g1f3,7 c2c4,5 b1c3,1
eq "order by weight, then as in the book; rounded shares" "$(o "MainBookFile=$TMP/ties.bin" -- book | grep ' weight ' | tr -s ' ')" " Nf3 g1f3 weight 7 39%
 d4 d2d4 weight 5 28%
 c4 c2c4 weight 5 28%
 Nc3 b1c3 weight 1 6%"
eq "BookFilter does not change the list" "$(o "MainBookFile=$MAIN" "BookFilter=50" -- book | grep -c ' weight ')" 2
out="$(o "MainBookFile=$MAIN" -- force e4 book)"
has "after e4: no moves" "$out" '^ *no moves for this position$'; has "after e4: the header is there" "$out" '^Main book: '

section "EXT-82  reasons"
r() { local w="$1"; shift; has "$w" "$(o "MainBookFile=$MAIN" "$@")" "$NOT$w\$"; }
r "UseBook is off" OwnBook=true UseBook=false -- book
r "UCI_AnalyseMode is on" OwnBook=true UCI_AnalyseMode=true -- book
r "Chess960" OwnBook=true UCI_Chess960=true -- book
r "BookDepth reached" OwnBook=true BookDepth=1 -- force e4 book
hasnt "BookDepth 1 in the start position: used" "$(o "MainBookFile=$MAIN" OwnBook=true BookDepth=1 -- book)" "$NOT"
r "book depth of the limited strength reached" OwnBook=true UCI_LimitStrength=true UCI_Elo=800 -- force e4 e5 Nf3 Nc6 Bc4 Bc5 c3 Nf6 d3 d6 O-O O-O book
r "book depth of the NpsLimit reached" OwnBook=true NpsLimit=390 -- book
r "book depth of the limited strength reached" OwnBook=true UCI_LimitStrength=true UCI_Elo=800 NpsLimit=390 -- book
hasnt "NpsLimit 391 in the start position: used" "$(o "MainBookFile=$MAIN" OwnBook=true NpsLimit=391 -- book)" "$NOT"
r "OwnBook is off" UseBook=false UCI_AnalyseMode=true UCI_Chess960=true BookDepth=1 -- force e4 book
r "UseBook is off" OwnBook=true UseBook=false UCI_AnalyseMode=true UCI_Chess960=true -- book
r "UCI_AnalyseMode is on" OwnBook=true UCI_AnalyseMode=true UCI_Chess960=true -- book

section "EXT-82  nothing changes"
out="$(o "MainBookFile=$MAIN" OwnBook=true -- fen book fen)"
eq "fen before and after" "$(printf '%s\n' "$out" | grep -cF "$START")" 2
hasnt "no move, no search" "$out" 'SiCE plays|info depth'
g() { o "MainBookFile=$TMP/ties.bin" OwnBook=true RandomSeed="$1" -- "${@:2}" new go | grep '^SiCE plays'; }
a=""; b=""; for s in 1 2 3 4 5 6; do a="$a$(g $s)"; b="$b$(g $s book book book)"; done
eq "random sequence: the same book moves with and without book" "$b" "$a"
ok "the six seeds do not all choose the same move" test "$(for s in 1 2 3 4 5 6; do g $s; done | sort -u | wc -l)" -gt 1
SICE_BOOK="$MAIN" py <<'P'
from uciclient import *
e = Engine(std=False, args=("--option", "MainBookFile=" + os.environ["SICE_BOOK"]))
e.send("new"); e.send("analyze"); e.wait(r"^ *6 +[+-]", 20); e.send("book")
_, l, _ = e.wait("^Analysis stopped", 10); check("analyze: book ends the analysis", l)
_, l, _ = e.wait("^Main book: ", 10); check("analyze: then the list", l)
e.quit()
P
finish
