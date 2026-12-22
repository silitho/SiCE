#!/bin/bash
# Shared runner. Source it, then: run_files <title> <test files...> ... and run_summary.
#
# Runs each test, prints one line per test and the full output of failed tests.
# A named file that does not exist is a failure. Matches of several hours (LONG_RUNS) are only listed.
# Environment: SICE_TEST_LOGS (folder for the logs, default: temporary folder), SICE_LONG=1 (run the matches too).

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export SICE_PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$TESTS_DIR/.." && pwd)}"
[ -n "$SICE_ENGINE" ] && export SICE_ENGINE
LOGS="${SICE_TEST_LOGS:-$(mktemp -d)}"; mkdir -p "$LOGS"
LONG_RUNS=" test_tim_09.sh test_nfr05_elo_2000.sh test_nfr09_elo_3000.sh test_nfr10_top5_engines.sh test_me91_arasan_200.sh test_me91_combined_200.sh test_str07_elo_calibration.sh "
R_PASS=0; R_FAIL=0; R_SKIP=0; R_CHECKS=0; R_CHECKS_SKIPPED=0; R_FAILED=""

run_files() {
    local title="$1" f rel log rc t0 sum; shift
    echo; echo "== $title"
    for f in "$@"; do
        rel="${f#"$TESTS_DIR"/}"
        if [ ! -f "$f" ]; then echo "  FAIL  $rel: file not found"; R_FAIL=$((R_FAIL + 1)); R_FAILED="$R_FAILED $rel"; continue; fi
        if [ -z "$SICE_LONG" ] && [ "${LONG_RUNS/ $(basename "$f") /}" != "$LONG_RUNS" ]; then
            echo "  SKIP  $rel (engine matches, start it separately)"; R_SKIP=$((R_SKIP + 1)); continue
        fi
        log="$LOGS/$(echo "$rel" | tr '/' '_').log"; t0=$SECONDS
        bash "$f" > "$log" 2>&1 < /dev/null; rc=$?
        sum="$(sed -nE 's/^RESULT pass=([0-9]+) fail=([0-9]+) skip=([0-9]+)$/\1 \2 \3/p' "$log" | tail -1)"
        local p=0 x=0 s=0; [ -n "$sum" ] && read -r p x s <<< "$sum"
        R_CHECKS=$((R_CHECKS + p + x)); R_CHECKS_SKIPPED=$((R_CHECKS_SKIPPED + s))
        sum="${sum:+$p of $((p + x)) checks$([ "$s" -gt 0 ] && echo ", $s skipped"), }$((SECONDS - t0)) s"
        case $rc in
            0) echo "  PASS  $rel ($sum)"; R_PASS=$((R_PASS + 1)) ;;
            77) echo "  SKIP  $rel ($sum)"; R_SKIP=$((R_SKIP + 1)) ;;
            *) echo "  FAIL  $rel ($sum, code $rc)"; R_FAIL=$((R_FAIL + 1)); R_FAILED="$R_FAILED $rel"
               grep -vE '^  PASS ' "$log" | tail -40 | sed 's/^/        | /' ;;
        esac
    done
}

# all test scripts of a folder (without subfolders)
run_dir() {
    local d="$TESTS_DIR/$1" files=() f
    for f in "$d"/test_*.sh "$d"/fuzz_test.sh; do
        [ -f "$f" ] && [ "$(basename "$f")" != test_utils.sh ] && files+=("$f")
    done
    if [ ${#files[@]} -eq 0 ]; then
        echo; echo "== $1"; echo "  FAIL  no tests found in $1"; R_FAIL=$((R_FAIL + 1)); R_FAILED="$R_FAILED $1"; return
    fi
    run_files "$1" "${files[@]}"
}

run_summary() {
    echo; echo "=========================================="
    echo "Tests: $R_PASS passed, $R_FAIL failed, $R_SKIP skipped"
    echo "Checks in tests with a RESULT line: $R_CHECKS, additionally skipped: $R_CHECKS_SKIPPED"
    echo "Logs: $LOGS"
    if [ $R_FAIL -gt 0 ]; then echo "FAILED:$R_FAILED"; exit 1; fi
    if [ $R_PASS -eq 0 ]; then echo "NOTHING WAS CHECKED"; exit 77; fi
    echo "ALL TESTS PASSED"; exit 0
}
