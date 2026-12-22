#!/bin/bash
# EXT-21 epd: bm, am, all modes
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EXT-21"
grep -m1 '"WAC.001"' "$DATA/wac.epd" | sed -E 's/bm [^;]*;/bm Qg6 Qh3;/' > "$TMP/t.epd"
echo 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - am f3 g4; id "am";' >> "$TMP/t.epd"
echo '6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - am Ra8#; id "wrong";' >> "$TMP/t.epd"
out="$(sice epd "$TMP/t.epd" 200 2>&1)"
has "bm Qg6 Qh3 (WAC.001)" "$out" '^1/3 WAC\.001: bm .* played [^ ]+ +ok$'
has "am f3 g4" "$out" '^2/3 am: .* played [^ ]+ +ok$'
has "am move is played: FAIL" "$out" '^3/3 wrong: .* played Ra8# +FAIL$'
has "Solved" "$out" '^Solved: 2/3 \([0-9.,]+ ?%\)'
has "Nodes" "$out" '^Nodes: '; has "Time" "$out" '^Time: '
has "UCI mode" "$(uci "epd $TMP/t.epd 100")" '^Solved: [0-3]/3 '
has "console mode" "$(con new "epd $TMP/t.epd 100")" '^Solved: [0-3]/3 '
finish
