#!/bin/bash
# NFR-05 milestone 1: 2000 Elo. Long run, usage: [games per opponent, 1000] [concurrency, 1]
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

. "$TESTS_DIR/lib/match.sh"
section "NFR-05  10 s + 0.1 s against Stockfish and Arasan with UCI_Elo 2000"
for m in sice_vs_stockfish sice_vs_arasan; do
    play $m "${1:-1000}" "${2:-1}" --opponent-elo 2000 --target-elo 2000
    verdict "$m: lower 95 % bound at least 2000"
done
finish
