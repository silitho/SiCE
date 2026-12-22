#!/bin/bash
# NFR-09 3000 Elo. Long run, usage: [games, 1000] [concurrency, 1]
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

. "$TESTS_DIR/lib/match.sh"
section "NFR-09  10 s + 0.1 s against Stockfish with UCI_Elo 3000"
play sice_vs_stockfish "${1:-1000}" "${2:-1}" --opponent-elo 3000 --target-elo 3000
verdict "lower 95 % bound at least 3000"
finish
