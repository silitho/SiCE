#!/bin/bash
# EXT-46 tool for the Elo calibration
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "EXT-46  --dry-run"
S="$PROJECT_DIR/tools/elo-calibration/elo_calibrate.py"
printf '#!/bin/bash\n' > "$TMP/fastchess"; chmod +x "$TMP/fastchess"
out="$(PATH="$TMP:$PATH" python3 "$S" --sice "$ENGINE" --opponent "A=/bin/cat:2000" --opponent "B=/bin/cat:2200" --levels 1200,1600 --runner fastchess --workdir "$TMP/w" --dry-run 2>&1)"
eq "one command line for each level and opponent" "$(printf '%s\n' "$out" | grep -c 'UCI_LimitStrength=true')" "4"
for l in 1200 1600; do eq "UCI_Elo=$l" "$(printf '%s\n' "$out" | grep -c "UCI_Elo=$l")" "2"; done

section "EXT-46  run with two levels and one opponent"
FC="$(command -v fastchess || echo "$TESTS_DIR/validation/tournaments/tools/fastchess/fastchess")"
if [ -n "$SICE_QUICK" ]; then skip "games: only with run_tests.sh --all or started alone"
elif [ ! -x "$FC" ]; then skip "fastchess is not installed (validation/tournaments/README.md)"
else
    # the opponent is SiCE itself, limited to 1600: this checks the tool, not the playing strength.
    # At 1 s + 0.01 s nearby levels play almost alike, therefore the levels are far apart.
    mkdir "$TMP/fc"; ln -s "$FC" "$TMP/fc/fastchess"
    printf '#!/bin/bash\n{ echo "setoption name UCI_LimitStrength value true"; echo "setoption name UCI_Elo value 1600"; while IFS= read -r l; do printf "%%s\n" "$l"; [ "$l" = quit ] && break; done; } | "%s" --no-ini\n' "$ENGINE" > "$TMP/opp"; chmod +x "$TMP/opp"
    out="$(cd "$TMP" && PATH="$TMP/fc:$PATH" python3 "$S" --sice "$ENGINE" --opponent "Opp=$TMP/opp:1600" --levels 1000,2200 --games 30 --tc 1+0.01 \
        --runner fastchess --concurrency 2 --openings "$TESTS_DIR/validation/tournaments/openings/openings_500.epd" --workdir "$TMP/run" --out "$TMP/report.md" 2>&1)"
    r="$(cat "$TMP/report.md" 2>/dev/null)"
    [ -n "$r" ] || fail "report written" "$out"
    for l in 1000 2200; do
        has "table by level: $l with games, score, performance, error and deviation" "$r" "^\| $l \| 30 \| [0-9.]+ % \| [0-9]+ \| [0-9]+ \| [+-][0-9]+ \| (yes|no) \|"
        row="$(printf '%s\n' "$r" | grep -E "^\| $l \| Opp \|" | tr -dc '0-9| ' | awk -F'|' '{print $4+$5+$6}')"
        eq "table by opponent: $l adds up to all games" "$row" 30
    done
    has "linear fit" "$r" '^Linear fit: measured = [0-9.]+ .{1,3} UCI_Elo [+-][0-9]+'
    has "table wanted strength -> UCI_Elo" "$r" '^\| 1600 \| [0-9]+ \|'
fi
finish
