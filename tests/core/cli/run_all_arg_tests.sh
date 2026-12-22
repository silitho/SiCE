#!/bin/bash
# SiCE - ARG-01 to ARG-10
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_files "ARG-01 to ARG-10" "$TESTS_DIR"/core/cli/test_arg_*.sh "$TESTS_DIR/core/cli/test_cli_args.sh"
run_summary
