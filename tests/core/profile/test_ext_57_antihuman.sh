#!/bin/bash
# EXT-57 anti-human profile
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"
F="$PROJECT_DIR/profiles/antihuman.txt"

section "EXT-57"
if [ ! -f "$F" ]; then fail "profiles/antihuman.txt exists"; finish; fi
got="$(tr -d '\r' < "$F" | sed -nE 's/^ *setoption name (.*) value (.*[^ ]) *$/\1 \2/p' | sort)"
eq "content of the SPEC" "$got" "$(printf '%s\n' "Contempt 15" "KeepQueen 15" "KeepRook 6" "OwnAttack 125" "OwnMobility 55" "OppMobility 55" "PiecePressure 120" "Lines 115" "KingTropism 30" | sort)"
has "entry in basic.ini" "$(tr -d '\r' < "$PROJECT_DIR/profiles/basic.ini")" '^Antihuman=antihuman\.txt$'
has "checkprofile: no problems" "$(sice checkprofile "$F" 2>&1)" 'no problems'
out="$(uci)"
has "Personality lists Antihuman" "$out" '^option name Personality type combo .* var Antihuman( |$)'
E="position fen r1bq1rk1/ppp2ppp/2np1n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 7"
a="$(white_eval "$(uci "setoption name Personality value Antihuman" "$E" eval)")"
out="$(uci "setoption name Personality value Antihuman" "$E" eval)"; hasnt "loads without an error" "$out" '^info string error'
eq "Personality Antihuman = PersonalityFile" "$a" "$(white_eval "$(uci "$PF $F" "$E" eval)")"
F1="$(uci "$E" eval)"; F2="$out"
if [ "$(printf '%s\n' "$F1" | sed '1,/^readyok/d')" != "$(printf '%s\n' "$F2" | sed '1,/^readyok/d')" ]; then pass "the profile changes eval"; else fail "the profile changes eval"; fi
out="$(LIMIT=170 sice fingerprint antihuman games 20 2>&1)"; rc=$?
eq "fingerprint antihuman games 20: exit code" "$rc" 0
has "fingerprint: table" "$out" 'default.*antihuman'
finish
