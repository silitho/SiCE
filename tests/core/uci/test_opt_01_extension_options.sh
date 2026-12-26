#!/bin/bash
# OPT-01 type, default and range of the options that SPEC section 21 describes (section 5: test_opt_01_option_table.sh)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "OPT-01  options of section 21"
out="$(uci)"
# SPEC ID | name | type, default and range as the SPEC states them
while IFS='|' read -r id name rest; do
    eq "$id $name" "$(printf '%s\n' "$out" | grep -F "option name $name type " | sed 's/.* type //')" "$rest"
done <<'T'
EXT-18|Bitbases|check default true
EXT-40|UCI_AnalyseMode|check default false
EXT-42|UseBook|check default true
EXT-42|VerboseBook|check default false
EXT-42|PrintPv|check default true
EXT-42|Taunting|check default false
EXT-42|CastleNotation|combo default move var move var O-O var take
EXT-42|BookDepth|spin default 0 min 0 max 500
EXT-43|BookLearning|check default false
EXT-43|BookLearnFile|string default sice.lrn
EXT-49|MultiPV_cp|spin default 0 min 0 max 10000
EXT-49|FiftyMoveDistance|spin default 50 min 5 max 50
EXT-49|White Contempt|check default false
EXT-53|NormalizeEval|check default false
EXT-55|HumanErrors|check default false
EXT-55|MoveError|spin default 0 min 0 max 1000
EXT-55|BlunderError|spin default 0 min 0 max 2000
EXT-55|BlunderPercent|spin default 0 min 0 max 100
EXT-56|PositionLearning|check default false
EXT-56|PositionLearnFile|string default sice-positions.lrn
EXT-56|PositionLearnMargin|spin default 50 min 10 max 1000
EXT-12|Save Hash to File|button
EXT-12|Load Hash from File|button
T
finish
