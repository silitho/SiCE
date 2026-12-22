#!/bin/bash
# STR-07 accuracy of UCI_Elo. Long run, usage: [games per level, 200] [concurrency, 1]
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

# A deviation is reported, it is not a failure (SPEC STR-07).
T="$TESTS_DIR/validation/tournaments"
SF="$T/engines/stockfish/stockfish"
section "STR-07  UCI_Elo 1200, 1600, 2000 against Stockfish limited to about the same Elo"
if [ ! -x "$SF" ] || [ ! -x "$T/tools/fastchess/fastchess" ]; then
    skip "Stockfish or fastchess is not installed (validation/tournaments/README.md)"; finish
fi
export PATH="$T/tools/fastchess:$PATH"
# SICE_STR07_DIR keeps the games there, finished levels are not played again
W="${SICE_STR07_DIR:-$TMP}"; mkdir -p "$W"
for level in 1200 1600 2000; do
    opp=$level; [ $opp -lt 1320 ] && opp=1320   # smallest UCI_Elo of Stockfish
    printf '#!/bin/bash\n{ echo "setoption name UCI_LimitStrength value true"; echo "setoption name UCI_Elo value %s"; while IFS= read -r l; do printf "%%s\n" "$l"; [ "$l" = quit ] && break; done; } | "%s"\n' $opp "$SF" > "$TMP/sf$opp"
    chmod +x "$TMP/sf$opp"
    if (cd "$TMP" && python3 "$PROJECT_DIR/tools/elo-calibration/elo_calibrate.py" --sice "$ENGINE" --opponent "Stockfish$opp=$TMP/sf$opp:$opp" \
        --levels $level --games "${1:-200}" --concurrency "${2:-1}" --openings "$T/openings/openings_500.epd" \
        --workdir "$W/w$level" --out "$W/$level.md" $([ -s "$W/$level.md" ] && echo --reuse)); then
        row="$(grep -E "^\| *$level " "$W/$level.md" | head -1)"
        if [ -n "$row" ]; then pass "level $level measured: $row"; else fail "level $level: no result" "$(cat "$W/$level.md")"; fi
    else fail "level $level: calibration ended with an error"; fi
done
finish
