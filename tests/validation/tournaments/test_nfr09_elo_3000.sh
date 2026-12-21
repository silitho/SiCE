#!/bin/bash
# SPEC NFR-09: playing strength of at least 3000 Elo (long-running test, P2).
#
# Plays against Stockfish limited to UCI_Elo 3000 at 10 s + 0.1 s with the balanced opening set.
# Passes if the lower 95 % bound is at least 3000. This is Stockfish's UCI_Elo scale, which is
# close to CCRL 40/4 but not a real CCRL Blitz rating. Arasan is left out: its limited strength
# does not match that scale (ME-190).
#
# Usage: ./test_nfr09_elo_3000.sh [games, default 1000] [concurrency, default 1]
# Fewer than 1000 games give no verdict. Exit code: 0 pass, 1 fail, 2 no verdict.
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
python3 "$DIR/tools/run_match.py" sice_vs_stockfish --manager fastchess --opponent-elo 3000 --target-elo 3000 \
    --tc 10+0.1 --games "${1:-1000}" --concurrency "${2:-1}"
RESULT=$?
case $RESULT in
    0) echo "PASS: NFR-09" ;;
    1) echo "FAIL: NFR-09" ;;
    *) echo "NO VERDICT: NFR-09" ;;
esac
exit $RESULT
