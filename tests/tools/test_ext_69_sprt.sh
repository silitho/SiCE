#!/bin/bash
# EXT-69 SPRT matches between two builds. With fastchess a few minutes of short games.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# A copy of the tool in the temporary folder, so that the runs do not appear among those in sprt/.
mkdir -p "$TMP/p/tools"; cp -R "$PROJECT_DIR/tools/sprt" "$TMP/p/tools/"
S="$TMP/p/tools/sprt/sprt.py"
FC="$(command -v fastchess || echo "$TESTS_DIR/validation/tournaments/tools/fastchess/fastchess")"
[ -x "$FC" ] || { printf '#!/bin/bash\necho "fastchess alpha 1.8.3"\n' > "$TMP/fc"; chmod +x "$TMP/fc"; DUMMY=1; }
[ -n "$DUMMY" ] && FC="$TMP/fc"
run() { SPRT_OUT="$(cd "$TMP/p" && python3 "$S" "$@" --fastchess "$FC" 2>&1)"; SPRT_RC=$?; }
folder() { ls -d "$TMP/p/sprt/$1"_* 2>/dev/null | tail -1; }
trap 'for d in "$TMP"/p/sprt/*/; do python3 "$S" stop "$d" >/dev/null 2>&1; done; rm -rf "$TMP"' EXIT

section "EXT-69  start --dry-run"
bounds() {
    local name="$1" want="$2" d; shift 2
    run start --new "$ENGINE" --base "$ENGINE" --name "$name" --dry-run "$@"; d="$(folder "$name")"
    if [ -z "$d" ]; then fail "$name: folder sprt/<name>_<time>" "$SPRT_OUT"; return; fi
    eq "$name: sprt in state.json" "$(python3 -c "
import json, sys
s = json.load(open(sys.argv[1] + '/state.json'))['sprt']
print(*[float(s[k]) for k in ('elo0', 'elo1', 'alpha', 'beta')])" "$d" 2>&1)" "$want"
    eq "$name: no games" "$(cat "$d"/*.pgn 2>/dev/null | grep -c '^\[Result')" 0
}
bounds gain "0.0 10.0 0.05 0.05"
bounds small "0.0 5.0 0.05 0.05" --test small
bounds noloss "-10.0 0.0 0.05 0.05" --test noloss
bounds own "-3.0 4.0 0.1 0.02" --elo0 -3 --elo1 4 --alpha 0.1 --beta 0.02

section "EXT-69  matches at 0.5 s + 0.01 s"
if [ -n "$SICE_QUICK" ]; then skip "games: only with run_tests.sh --all or started alone"; finish; fi
if [ -n "$DUMMY" ]; then skip "fastchess is not installed (validation/tournaments/README.md)"; finish; fi
match() {
    local name="$1" text="$2" rc="$3" d; shift 3
    run start --new "$ENGINE" --base "$ENGINE" --name "$name" --tc 0.5+0.01 --concurrency 2 --wait "$@"
    eq "$name: exit code of --wait" "$SPRT_RC" "$rc"; has "$name: $text" "$SPRT_OUT" "$text"
    d="$(folder "$name")"
    out="$(python3 "$S" status "$d" 2>&1)"; eq "$name: exit code of status" $? "$rc"; has "$name: status" "$out" "$text"
    ok "$name: summary.txt" test -s "$d/summary.txt"
}
match stronger PASSED 0 --base-option UCI_LimitStrength=true --base-option UCI_Elo=1500
match weaker FAILED 1 --new-option UCI_LimitStrength=true --new-option UCI_Elo=1500
match equal "NO DECISION" 3 --max-games 12

section "EXT-69  stop and resume"
# fastchess counts in "status" after every 10 pairs
games() { python3 "$S" status "$d" 2>&1 | sed -nE 's/^Games: ([0-9]+),.*/\1/p'; }
run start --new "$ENGINE" --base "$ENGINE" --name pause --tc 0.5+0.01 --concurrency 2 --max-games 60
d="$(folder pause)"; t=0
while [ "$(games)" -lt 20 ] 2>/dev/null || [ -z "$(games)" ]; do sleep 2; t=$((t + 2)); [ $t -ge 150 ] && break; done
python3 "$S" stop "$d" > /dev/null 2>&1; a="$(games)"
ok "stopped after $a games" test "${a:-0}" -ge 20 -a "${a:-0}" -lt 60
sleep 5; eq "no further games after stop" "$(games)" "$a"
out="$(python3 "$S" resume "$d" --wait 2>&1)"; rc=$?
eq "resume plays on to the end: exit code" "$rc" 3
eq "status counts the games from before" "$(games)" 60
# A pair that stop interrupted is played again, so its first game may be in the PGN twice; the SPEC only fixes the count of status.
ok "all games are in the PGN" test "$(cat "$d"/*.pgn | grep -c '^\[Result')" -ge 60
finish
