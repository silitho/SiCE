#!/bin/bash
# SPEC NFR-05: playing strength, milestone 1 = 2000 Elo (long-running test).
#
# Plays against Stockfish and Arasan, both limited to UCI_Elo 2000, at 10 s + 0.1 s with the
# balanced opening set. Passes if the lower 95 % bound is at least 2000 against both.
# Arasan's limited strength is weak for its number (ME-190); Stockfish is the harder test.
#
# Usage: ./test_nfr05_elo_2000.sh [games per opponent, default 1000] [concurrency, default 1]
# Fewer than 1000 games give no verdict. Exit code: 0 pass, 1 fail, 2 no verdict.
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULT=0
for MATCH in sice_vs_stockfish sice_vs_arasan; do
    python3 "$DIR/tools/run_match.py" "$MATCH" --manager fastchess --opponent-elo 2000 --target-elo 2000 \
        --tc 10+0.1 --games "${1:-1000}" --concurrency "${2:-1}"
    CODE=$?
    [ "$CODE" -gt "$RESULT" ] && RESULT=$CODE
done
case $RESULT in
    0) echo "PASS: NFR-05" ;;
    1) echo "FAIL: NFR-05" ;;
    *) echo "NO VERDICT: NFR-05" ;;
esac
exit $RESULT
