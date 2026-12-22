#!/bin/bash
# Long runs: engine matches through validation/tournaments/tools/run_match.py. Source it after common.sh.
MATCH="$TESTS_DIR/validation/tournaments/tools/run_match.py"

# play <match> <games> <concurrency> [run_match options] : sets MATCH_CODE, MATCH_PGN and MATCH_OUT
play() {
    local match="$1" games="$2" conc="$3"; shift 3
    if [ ! -x "$TESTS_DIR/validation/tournaments/tools/fastchess/fastchess" ]; then
        skip "$match: fastchess is not installed (validation/tournaments/README.md)"; MATCH_CODE=77; return 1
    fi
    python3 "$MATCH" "$match" --manager fastchess --tc 10+0.1 --games "$games" --concurrency "$conc" --sice "$ENGINE" "$@" 2>&1 | tee "$TMP/match.txt"
    MATCH_CODE=${PIPESTATUS[0]}
    MATCH_OUT="$(cat "$TMP/match.txt")"
    MATCH_PGN="$TESTS_DIR/validation/tournaments/$(sed -n 's/^Folder: //p' "$TMP/match.txt" | head -1)/games.pgn"
}

# verdict <text> : result of the last match with an Elo target
verdict() {
    case "$MATCH_CODE" in
        0) pass "$1" ;;
        1) fail "$1" ;;
        77) ;;
        *) if printf '%s\n' "$MATCH_OUT" | grep -q 'NOT USABLE\|ended with exit code'; then fail "$1: match not usable"
           else skip "$1: no verdict (too few games)"; fi ;;
    esac
}
