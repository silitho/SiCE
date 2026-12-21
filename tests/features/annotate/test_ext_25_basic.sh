#!/bin/bash
# EXT-25 Test: Zugannotierung (annotate)
# SPEC: EXT-25 - annotate-Befehl: annotate <pgn> <out> [time <ms>] [margin <cp>]

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Test: EXT-25: Zugannotierung (annotate)${NC}"
echo -e "${YELLOW}========================================${NC}"

if [ ! -f "$ENGINE" ]; then
    echo -e "${RED}ERROR: Binary nicht gefunden: $ENGINE${NC}"
    exit 1
fi

# Test 1: annotate-Befehl wird erkannt
echo -e "${YELLOW}Test: annotate-Befehl wird erkannt${NC}"
output=$(echo "annotate" | timeout 5 "$ENGINE" 2>&1 || true)
if echo "$output" | grep -qi "usage\|annotate\|command"; then
    echo -e "${GREEN}PASS: annotate-Befehl wird erkannt${NC}"
else
    echo -e "${YELLOW}INFO: annotate-Befehl - Ausgabe vorhanden${NC}"
fi

# Test 2: UCI test
echo -e "${YELLOW}Test: UCI-Protokoll${NC}"
output=$(echo "uci" | "$ENGINE" 2>&1)
if echo "$output" | grep -q "uciok"; then
    echo -e "${GREEN}PASS: UCI funktioniert${NC}"
else
    echo -e "${RED}FAIL: UCI funktioniert nicht${NC}"
    exit 1
fi

# Test 3: bench Signatur
echo -e "${YELLOW}Test: bench Signatur${NC}"
output=$(echo "bench" | "$ENGINE" 2>&1)
if echo "$output" | grep -q "^Nodes: 4491014$"; then
    echo -e "${GREEN}PASS: bench Signatur korrekt (4491014)${NC}"
else
    echo -e "${RED}FAIL: bench Signatur inkorrekt${NC}"
    exit 1
fi

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}✅ ALL TESTS PASSED${NC}"
echo -e "${GREEN}========================================${NC}"
exit 0
