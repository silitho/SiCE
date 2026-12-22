#!/bin/bash
# EXT-46 tool for the Elo calibration
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "EXT-46  --dry-run"
S="$PROJECT_DIR/tools/elo-calibration/elo_calibrate.py"
printf '#!/bin/bash\n' > "$TMP/fastchess"; chmod +x "$TMP/fastchess"
out="$(PATH="$TMP:$PATH" python3 "$S" --sice "$ENGINE" --opponent "A=/bin/cat:2000" --opponent "B=/bin/cat:2200" --levels 1200,1600 --runner fastchess --workdir "$TMP/w" --dry-run 2>&1)"
eq "one command line for each level and opponent" "$(printf '%s\n' "$out" | grep -c 'UCI_LimitStrength=true')" "4"
for l in 1200 1600; do eq "UCI_Elo=$l" "$(printf '%s\n' "$out" | grep -c "UCI_Elo=$l")" "2"; done
skip "report with both tables and linear fit: needs real games (long run)"
finish
