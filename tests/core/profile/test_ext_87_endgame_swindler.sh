#!/bin/bash
# EXT-87 endgame and swindler profile (FR-177). The two style comparisons play 200 games and take about a minute.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
P="$PROJECT_DIR/profiles"
E="position fen r1bq1rk1/ppp2ppp/2np1n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 7"

# profile <file name> <entry> <values of the SPEC, one per line>
profile() {
    local f="$P/$1.txt" out
    section "EXT-87  profiles/$1.txt"
    if [ ! -f "$f" ]; then fail "the file exists"; return; fi
    eq "content of the SPEC" "$(tr -d '\r' < "$f" | sed -nE 's/^ *setoption name (.*) value (.*[^ ]) *$/\1 \2/p' | sort)" "$(printf '%s\n' "$3" | sort)"
    eq "entry in basic.ini, set all" "$(tr -d '\r' < "$P/basic.ini" | awk -F= '/^PERSONALITY_SET=/{s=$2} s=="all"' | grep -cx "$2=$1.txt")" 1
    has "checkprofile: no problems" "$(sice checkprofile "$f" 2>&1)" 'no problems'
    has "Personality lists $2" "$(uci)" "^option name Personality type combo .* var $2( |\$)"
    out="$(uci "setoption name Personality value $2" "$E" eval)"; hasnt "Personality $2 loads without an error" "$out" '^info string error'
    eq "same evaluation as with PersonalityFile" "$(white_eval "$out")" "$(white_eval "$(uci "$PF $f" "$E" eval)")"
    if [ "$(printf '%s\n' "$out" | grep -E '^(Mobility|King safety|Pawn structure|Passed|Material|Pieces|Total)')" != "$(uci "$E" eval | grep -E '^(Mobility|King safety|Pawn structure|Passed|Material|Pieces|Total)')" ]; then pass "the profile changes eval"; else fail "the profile changes eval"; fi
}
profile endgame Endgame "KeepKnight -25
KeepBishop -25
KeepRook -40
KeepQueen -120
OwnAttack 80
OppAttack 115
KingTropism 10
PawnStorm 60
PassedPawns 125
BishopPairEg 60"
profile swindler Swindler "Contempt 40
Material 88
KeepKnight 5
KeepBishop 5
KeepRook 10
KeepQueen 40
OwnAttack 170
OppAttack 90
OwnMobility 65
PiecePressure 135
KingTropism 50
PawnStorm 140
PawnShield 95
Lines 120"
eq "Swindle does not load the swindler profile: same evaluation" "$(white_eval "$(uci "setoption name Swindle value true" "$E" eval)")" "$(white_eval "$(uci "$E" eval)")"

section "EXT-87  style in 100 games each"
LIMIT=900 sice fingerprint endgame games 100 > "$TMP/e" 2>&1 & a=$!
LIMIT=900 sice fingerprint swindler games 100 > "$TMP/s" 2>&1 & b=$!
wait $a; eq "fingerprint endgame: exit code" "$?" 0
wait $b; eq "fingerprint swindler: exit code" "$?" 0
# more|less <file> <row> : the profile (second column) against default (first column)
cmp() { local v; v="$(grep "^$3" "$TMP/$2" | awk '{print $(NF-1), $NF}')"; ok "$4: $3 default ${v% *}, profile ${v#* }" awk -v a="${v% *}" -v b="${v#* }" "BEGIN {exit !(a != \"\" && b $1 a)}"; }
cmp ">" e "Captures per 100 plies" "endgame, more"
cmp ">" e "Exchanges (recaptures) per 100 plies" "endgame, more"
cmp ">" s "Sacrifices (SEE < 0) per 100 plies" "swindler, more"
cmp "<" s "Exchanges (recaptures) per 100 plies" "swindler, fewer"
finish
