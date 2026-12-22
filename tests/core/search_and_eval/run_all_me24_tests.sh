#!/bin/bash
# SiCE - search and evaluation (ME-24)
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/run.sh"
run_dir core/search
run_dir core/eval
run_summary
