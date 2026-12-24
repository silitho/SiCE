#!/bin/bash
# Shared helpers for the acceptance tests in tests/. Source it, do not run it.
#
#   section "ID title"             heading
#   has   "text" "$out" 'regex'    output contains a line matching the regex (ERE)
#   hasnt "text" "$out" 'regex'    ... contains no such line
#   eq    "text" "$got" "$want"    strings are equal
#   ok    "text" command ...       command returns 0, e.g. ok "nps" test "$n" -ge 1000
#   skip  "text"                   could not be checked here (missing data, long run)
#   finish                         summary and exit code
#
# Exit codes: 0 = passed, 1 = at least one check failed, 77 = nothing was checked (skipped).
# A check never passes by default: every branch ends in pass, fail or skip.
#
# Environment: SICE_ENGINE (program under test), SICE_SYZYGY_PATH (Syzygy tables),
# both can also be set in tests/local.env, which is not versioned.

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$TESTS_DIR/.." && pwd)}"
_engine="$SICE_ENGINE"; _syzygy="$SICE_SYZYGY_PATH"
[ -f "$TESTS_DIR/local.env" ] && . "$TESTS_DIR/local.env"
ENGINE="${_engine:-${SICE_ENGINE:-$PROJECT_DIR/build/sice}}"
SYZYGY="${_syzygy:-$SICE_SYZYGY_PATH}"
DATA="$TESTS_DIR/data"
export SICE_ENGINE="$ENGINE" SICE_SYZYGY_PATH="$SYZYGY" SICE_PROJECT_DIR="$PROJECT_DIR"
export PYTHONPATH="$TESTS_DIR/lib" PYTHONDONTWRITEBYTECODE=1

# node count of `bench` for the current version (docs/SPEC.md, TOOL-01)
BENCH_NODES=4017203
STARTFEN="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

PASS=0; FAIL=0; SKIP=0
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

pass() { PASS=$((PASS + 1)); echo "  PASS  $1"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL  $1"; [ -n "$2" ] && printf '%s\n' "$2" | tail -n "${3:-12}" | cut -c1-300 | sed 's/^/        | /'; return 0; }
skip() { SKIP=$((SKIP + 1)); echo "  SKIP  $1"; }
section() { echo; echo "== $1"; }

has()   { if printf '%s\n' "$2" | grep -Eq -- "$3"; then pass "$1"; else fail "$1 (missing: $3)" "$2"; fi; }
hasnt() { if printf '%s\n' "$2" | grep -Eq -- "$3"; then fail "$1 (unexpected: $3)" "$(printf '%s\n' "$2" | grep -E -- "$3" | head -3)"; else pass "$1"; fi; }
eq()    { if [ "$2" = "$3" ]; then pass "$1 ($2)"; else fail "$1: got '$2', expected '$3'"; fi; }
ok()    { local t="$1"; shift; if "$@" 2>/dev/null; then pass "$t"; else fail "$t [$*]"; fi; }

finish() {
    echo
    echo "RESULT pass=$PASS fail=$FAIL skip=$SKIP"
    [ "$FAIL" -gt 0 ] && exit 1
    [ "$PASS" -eq 0 ] && exit 77
    exit 0
}

if [ ! -x "$ENGINE" ]; then
    echo "  FAIL  program not found: $ENGINE (build it or set SICE_ENGINE)"
    exit 1
fi

# Runs the program with a time limit and without the personal startup file.
sice() {
    if command -v timeout >/dev/null 2>&1; then timeout "${LIMIT:-60}" "$ENGINE" --no-ini "$@"
    else "$ENGINE" --no-ini "$@"; fi
}
# Console mode: one argument per input line.
con() { printf '%s\n' "$@" | sice 2>&1; }
# UCI mode with the standard test environment of SPEC section 0.
uci() {
    printf '%s\n' uci "setoption name Threads value 1" "setoption name Hash value 16" \
        "setoption name RandomSeed value 1" ucinewgame isready "$@" | sice 2>&1
}

best()      { printf '%s\n' "$1" | awk '/^bestmove/{m=$2} END{print m}'; }
last_info() { printf '%s\n' "$1" | grep -E '^info depth .* pv ' | tail -1; }
# value after a keyword in the last info line: info_val "$out" nodes
info_val()  { last_info "$1" | awk -v k="$2" '{for(i=1;i<NF;i++) if($i==k){print $(i+1); exit}}'; }
# last score as "cp 12" or "mate 2"
score()     { last_info "$1" | awk '{for(i=1;i<NF;i++) if($i=="score"){print $(i+1),$(i+2); exit}}'; }
nodes()     { printf '%s\n' "$1" | awk '/^Nodes: /{n=$2} END{print n}'; }
# one term of eval: term "$out" Threats mg|eg|blended
term()      { printf '%s\n' "$1" | awk -v t="$2" -v c="${3:-blended}" 'index($0,t" ")==1{o=(c=="mg")?2:(c=="eg")?1:0; print $(NF-o); exit}'; }
white_eval(){ printf '%s\n' "$1" | sed -n 's/^Eval (White): //p' | tail -1; }

need_syzygy() {
    if [ -n "$SYZYGY" ] && ls "$SYZYGY"/KQvK.rtbw >/dev/null 2>&1; then return 0; fi
    skip "$1: no Syzygy tables (set SICE_SYZYGY_PATH or tests/local.env)"; return 1
}

# Python checks with a live connection to the engine (tests/lib/uciclient.py).
# Reads the program from stdin; its PASS/FAIL/SKIP lines are counted here.
py() {
    local out rc line
    out="$(python3 - "$@" 2>"$TMP/py.err")"; rc=$?
    while IFS= read -r line; do
        case "$line" in
            "PASS "*) pass "${line#PASS }" ;;
            "FAIL "*) fail "${line#FAIL }" ;;
            "SKIP "*) skip "${line#SKIP }" ;;
            ?*) echo "        $line" ;;
        esac
    done <<< "$out"
    [ $rc -eq 0 ] || fail "python part ended with code $rc" "$(cat "$TMP/py.err")"
}

# Piece values line of eval, e.g. "$(values "$out")" = "P 71/120 N 501/383 B 503/410 R 456/705 Q 1058/1130"
values() { printf '%s\n' "$1" | sed -n 's/^Piece values Mg\/Eg: //p' | tail -1 | sed -E 's/ *\(.*//; s/  +/ /g'; }
DEFAULT_VALUES="P 71/120 N 501/383 B 503/410 R 456/705 Q 1058/1130"
# DEFAULT_VALUES with other numbers for a piece, e.g. "$(values_with P 90/120)"
values_with() { printf '%s\n' "$DEFAULT_VALUES" | sed -E "s#$1 [0-9]+/[0-9]+#$1 $2#"; }
PF="setoption name PersonalityFile value"
