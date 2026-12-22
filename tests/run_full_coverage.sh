#!/bin/bash
# SiCE - runs all functional tests with a coverage build.
# Without SICE_ENGINE: builds build-coverage/, runs the tests, prints the report and removes build-coverage/.
# With SICE_ENGINE (CI): only runs the tests with that program, the caller builds and evaluates.
# Failed tests are reported, the coverage report is still made; the exit code is that of the tests.
TESTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SICE_PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$TESTS/.." && pwd)}"
if [ -n "$SICE_ENGINE" ]; then export SICE_ENGINE; exec "$TESTS/run_tests.sh"; fi

BUILD="$SICE_PROJECT_DIR/build-coverage"
trap 'rm -rf "$BUILD"' EXIT
cmake -S "$SICE_PROJECT_DIR" -B "$BUILD" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_FLAGS="--coverage" > /dev/null &&
    cmake --build "$BUILD" --target sice --parallel || { echo "coverage build failed" >&2; exit 1; }
export SICE_ENGINE="$BUILD/sice"
"$TESTS/run_tests.sh"; rc=$?
cd "$BUILD" || exit 1
lcov --capture --directory . --output-file coverage.info --ignore-errors inconsistent,unsupported,format,gcov > /dev/null &&
    lcov --remove coverage.info '*/tests/*' '*/third_party/*' '*/chess-library/*' '*/fathom/*' '*/usr/*' '*/Xcode*' --output-file filtered.info --ignore-errors unused,inconsistent,unsupported,format > /dev/null &&
    lcov --list filtered.info --ignore-errors inconsistent,unsupported,format
exit $rc
