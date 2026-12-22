#!/bin/bash
# Test: STAT-001 - Clang-Tidy static analysis of src/
#
# Fails on findings of the Clang Static Analyzer in src/ (null dereference, use after free, out of
# bounds, leaks) and on files that cannot be analysed. All other checks, the analyzer's padding and
# dead store hints and findings in the vendored libraries are only counted and written to the report.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common.sh"

REPORT="$SCRIPT_DIR/../../results/clang-tidy-report.txt"   # ignored by Git
CHECKS="-*,clang-analyzer-*,bugprone-*,performance-*,modernize-*,readability-*,misc-*"

echo "Test: Clang-Tidy Static Analysis (STAT-001)"

if ! command -v clang-tidy >/dev/null; then
    echo "SKIP: clang-tidy not found (Linux: apt-get install clang-tidy, macOS: see README.md)"
    exit "$SKIP_CODE"
fi

# Own build folder, so the normal build/ is never reconfigured
DB_DIR="$PROJECT_DIR/build/checks/clang-tidy"
if ! cmake -S "$PROJECT_DIR" -B "$DB_DIR" -DCMAKE_EXPORT_COMPILE_COMMANDS=ON >/dev/null; then
    echo "FAIL: cmake could not create compile_commands.json"
    exit 1
fi

mkdir -p "$(dirname "$REPORT")"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
JOBS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)

echo "Analysing $(ls "$PROJECT_DIR"/src/*.cpp | wc -l | tr -d ' ') files with $JOBS jobs ..."
# One output file per source file, so parallel runs cannot mix their lines
find "$PROJECT_DIR/src" -name '*.cpp' -print0 | xargs -0 -P "$JOBS" -I{} bash -c '
    clang-tidy -p "$1" --quiet --checks="$2" "$4" > "$3/$(basename "$4").txt" 2>&1 ||
        echo "$4" >> "$3/failed"
' _ "$DB_DIR" "$CHECKS" "$TMP" {}

# The same header finding appears once per including file: count each one only once.
# Relative paths keep the local folder out of the report.
cat "$TMP"/*.txt | sed "s#$PROJECT_DIR/##g" > "$REPORT"
count() { grep -E "(warning|error): .*\[$1" "$REPORT" | sort -u | wc -l | tr -d ' '; }

findings=$(grep -E "^src/.*(warning|error): .*\[clang-analyzer-" "$REPORT" |
    grep -vE "clang-analyzer-(optin|deadcode)\." | sort -u)

echo ""
echo "Hints clang-analyzer (all files): $(count clang-analyzer-)"
for group in bugprone performance modernize readability misc; do
    echo "Hints $group: $(count "$group-")"
done
echo "Report: $REPORT"
echo ""

status=0
if [ -f "$TMP/failed" ]; then
    echo "FAIL: clang-tidy could not analyse:"
    cat "$TMP/failed"
    status=1
fi
if [ -n "$findings" ]; then
    echo "FAIL: findings of the static analyzer:"
    echo "$findings"
    status=1
fi
[ $status -eq 0 ] && echo "STAT-001: PASSED"
exit $status
