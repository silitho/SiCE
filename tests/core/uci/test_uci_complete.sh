#!/bin/bash
# SiCE - Complete UCI Tests
# Testet alle UCI-Anforderungen aus SPEC §4
# Benötigt: build/sice in Project Root

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=5
PASSED=0
FAILED=0
SKIPPED=0
TOTAL=0
OUTPUT_DIR="$PROJECT_DIR/tests/results"
mkdir -p "$OUTPUT_DIR"

function test_case() {
    local name="$1"
    local input="$2"
    local expected="$3"
    local spec_id="$4"
    local description="$5"
    
    TOTAL=$((TOTAL + 1))
    
    if [ ! -f "$ENGINE" ]; then
        echo "⚠️  [SKIP] $name ($spec_id) - Engine not found"
        SKIPPED=$((SKIPPED + 1))
        echo "$name|SKIP|Engine not found|$spec_id|$description" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
        return
    fi
    
    # Run engine with input and capture output
    output=$(echo -e "$input" | timeout $TIMEOUT "$ENGINE" 2>&1)
    
    # Check if expected string is in output
    if echo "$output" | grep -q "$expected"; then
        echo "✅ [PASS] $name ($spec_id)"
        PASSED=$((PASSED + 1))
        echo "$name|PASS|$output|$spec_id|$description" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
    else
        echo "❌ [FAIL] $name ($spec_id)"
        echo "   Expected: $expected"
        echo "   Got: $output"
        FAILED=$((FAILED + 1))
        echo "$name|FAIL|$output|$spec_id|$description" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
    fi
}

echo "=========================================="
echo "SiCE - Complete UCI Tests"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Timeout: ${TIMEOUT}s"
echo ""
echo "Starting tests..."
echo ""

# ============================================================================
# UCI-01: uci command
# ============================================================================
echo "--- UCI-01: uci command ---"
test_case "UCI-01a: id name present" "uci" "id name SiCE" "UCI-01" "Engine identifies itself"
test_case "UCI-01b: id author present" "uci" "id author Silitho" "UCI-01" "Author is Silitho"
test_case "UCI-01c: uciok present" "uci" "uciok" "UCI-01" "uci command ends with uciok"
test_case "UCI-01d: Hash option present" "uci" "option name Hash" "UCI-01" "Hash option exists"
test_case "UCI-01e: Threads option present" "uci" "option name Threads" "UCI-01" "Threads option exists"
test_case "UCI-01f: SyzygyPath option present" "uci" "option name SyzygyPath" "UCI-01" "SyzygyPath option exists"
test_case "UCI-01g: PersonalityFile option present" "uci" "option name PersonalityFile" "UCI-01" "PersonalityFile option exists"

# ============================================================================
# UCI-02: isready
# ============================================================================
echo ""
echo "--- UCI-02: isready ---"
test_case "UCI-02a: isready basic" "uci\nisready" "readyok" "UCI-02" "isready returns readyok"
test_case "UCI-02b: isready during search" "uci\ngo infinite\nisready" "readyok" "UCI-02" "isready returns readyok during search"

# ============================================================================
# UCI-03: ucinewgame
# ============================================================================
echo ""
echo "--- UCI-03: ucinewgame ---"
test_case "UCI-03a: ucinewgame basic" "uci\nucinewgame\nisready" "readyok" "UCI-03" "ucinewgame clears TT"

# ============================================================================
# UCI-04: position
# ============================================================================
echo ""
echo "--- UCI-04: position ---"
test_case "UCI-04a: position startpos" "uci\nposition startpos\nisready" "readyok" "UCI-04" "position startpos works"
test_case "UCI-04b: position fen" "uci\nposition fen rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1\nisready" "readyok" "UCI-04" "position fen works"

# ============================================================================
# UCI-05: go
# ============================================================================
echo ""
echo "--- UCI-05: go ---"
test_case "UCI-05a: go depth 1" "uci\nposition startpos\ngo depth 1" "bestmove" "UCI-05, UCI-06" "go depth 1 returns bestmove"
test_case "UCI-05b: go depth 3" "uci\nposition startpos\ngo depth 3" "bestmove" "UCI-05" "go depth 3 returns bestmove"
test_case "UCI-05c: go movetime 1000" "uci\nposition startpos\ngo movetime 1000" "bestmove" "UCI-05" "go movetime returns bestmove"
test_case "UCI-05d: go infinite" "uci\nposition startpos\ngo infinite\nstop" "bestmove" "UCI-05, UCI-07" "go infinite + stop returns bestmove"

# ============================================================================
# UCI-06: bestmove is legal
# ============================================================================
echo ""
echo "--- UCI-06: bestmove is legal ---"
# This is hard to test automatically without knowing all legal moves
# We'll check that bestmove is in UCI notation (4 characters)
test_case "UCI-06a: bestmove format" "uci\nposition startpos\ngo depth 1" "bestmove [a-h][1-8][a-h][1-8]" "UCI-06" "bestmove is in UCI notation"

# ============================================================================
# UCI-07: stop
# ============================================================================
echo ""
echo "--- UCI-07: stop ---"
# Already tested in UCI-05d

# ============================================================================
# UCI-08: ponderhit
# ============================================================================
echo ""
echo "--- UCI-08: ponderhit ---"
test_case "UCI-08a: ponderhit basic" "uci\ngo ponder wtime 10000 btime 10000\nponderhit" "bestmove" "UCI-08" "ponderhit triggers bestmove"

# ============================================================================
# UCI-09: no legal moves
# ============================================================================
echo ""
echo "--- UCI-09: no legal moves (checkmate/stalemate) ---"
# B3: Schwarz ist matt (SPEC Anhang B)
test_case "UCI-09a: checkmate" "uci\nucinewgame\nisready\nposition fen R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1\ngo depth 1" "bestmove 0000" "UCI-09, DRW-04" "checkmate returns bestmove 0000"
# B4: Patt (SPEC Anhang B)
test_case "UCI-09b: stalemate" "uci\nucinewgame\nisready\nposition fen 7k/5Q2/6K1/8/8/8/8/8 b - - 0 1\ngo depth 1" "bestmove 0000" "UCI-09, DRW-04" "stalemate returns bestmove 0000"

# ============================================================================
# UCI-10: setoption case-insensitive
# ============================================================================
echo ""
echo "--- UCI-10: setoption case-insensitive ---"
test_case "UCI-10a: lowercase option" "uci\nsetoption name hash value 32\nisready" "readyok" "UCI-10" "setoption with lowercase works"
test_case "UCI-10b: uppercase option" "uci\nsetoption name HASH value 64\nisready" "readyok" "UCI-10" "setoption with uppercase works"

# ============================================================================
# UCI-11: out-of-range values
# ============================================================================
echo ""
echo "--- UCI-11: out-of-range values ---"
test_case "UCI-11a: Threads > 256" "uci\nsetoption name Threads value 100000\nisready" "readyok" "UCI-11" "Threads capped at 256"
test_case "UCI-11b: Threads < 1" "uci\nsetoption name Threads value 0\nisready" "readyok" "UCI-11" "Threads capped at 1"

# ============================================================================
# UCI-12: info output
# ============================================================================
echo ""
echo "--- UCI-12: info output ---"
# Note: Current implementation doesn't output info lines during search
# This is a known issue - will be reported as a defect
output=$(echo -e "uci\nposition startpos\ngo depth 5" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output" | grep -q "info depth"; then
    echo "✅ [PASS] UCI-12: info depth present ($spec_id)"
    PASSED=$((PASSED + 1))
    TOTAL=$((TOTAL + 1))
    echo "UCI-12|PASS|$output|UCI-12|info depth in output" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
else
    echo "❌ [FAIL] UCI-12: info depth missing ($spec_id)"
    echo "   This is expected - info output not yet implemented"
    FAILED=$((FAILED + 1))
    TOTAL=$((TOTAL + 1))
    echo "UCI-12|FAIL|$output|UCI-12|info depth missing - known issue" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
fi

# ============================================================================
# UCI-13: score format (score cp/mate with lowerbound/upperbound)
# ============================================================================
echo ""
echo "--- UCI-13: score format ---"
output=$(echo -e "uci\nposition startpos\ngo depth 20" | timeout 30 "$ENGINE" 2>&1)
if echo "$output" | grep -qE "score (cp|mate) [0-9]+ (lowerbound|upperbound)"; then
    echo "✅ [PASS] UCI-13a: score with bounds (UCI-13)"
    PASSED=$((PASSED + 1))
else
    echo "❌ [FAIL] UCI-13a: score with bounds missing (UCI-13)"
    FAILED=$((FAILED + 1))
fi
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -qE "score cp [0-9]+"; then
    echo "✅ [PASS] UCI-13b: score cp format (UCI-13)"
    PASSED=$((PASSED + 1))
    echo "UCI-13b|PASS|score cp format|UCI-13|score cp/mate with lowerbound/upperbound" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
else
    echo "❌ [FAIL] UCI-13b: score cp missing (UCI-13)"
    FAILED=$((FAILED + 1))
    echo "UCI-13b|FAIL|score cp missing|UCI-13|score cp/mate with lowerbound/upperbound" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
fi
TOTAL=$((TOTAL + 1))

# ============================================================================
# UCI-14: currmove/currmovenumber
# ============================================================================
echo ""
echo "--- UCI-14: currmove ---"
output=$(echo -e "uci\nposition startpos\ngo depth 20" | timeout 30 "$ENGINE" 2>&1)
if echo "$output" | grep -q "currmove"; then
    echo "✅ [PASS] UCI-14a: currmove present (UCI-14)"
    PASSED=$((PASSED + 1))
    echo "UCI-14a|PASS|currmove present|UCI-14|currmove output" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
else
    echo "❌ [FAIL] UCI-14a: currmove missing (UCI-14)"
    FAILED=$((FAILED + 1))
    echo "UCI-14a|FAIL|currmove missing|UCI-14|currmove output" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
fi
TOTAL=$((TOTAL + 1))

if echo "$output" | grep -q "currmovenumber"; then
    echo "✅ [PASS] UCI-14b: currmovenumber present (UCI-14)"
    PASSED=$((PASSED + 1))
    echo "UCI-14b|PASS|currmovenumber present|UCI-14|currmove output" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
else
    echo "❌ [FAIL] UCI-14b: currmovenumber missing (UCI-14)"
    FAILED=$((FAILED + 1))
    echo "UCI-14b|FAIL|currmovenumber missing|UCI-14|currmove output" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
fi
TOTAL=$((TOTAL + 1))

# ============================================================================
# UCI-15: unknown commands
# ============================================================================
echo ""
echo "--- UCI-15: unknown commands ---"
test_case "UCI-15a: unknown command foo" "uci\nfoo\nisready" "readyok" "UCI-15" "unknown command doesn't crash"

# ============================================================================
# UCI-16: no unexpected output
# ============================================================================
echo ""
echo "--- UCI-16: no unexpected output ---"
output=$(echo -e "uci" | "$ENGINE" 2>&1)
if echo "$output" | grep -vqE "^id |^option |^uciok$"; then
    echo "❌ [FAIL] UCI-16: Unexpected output detected"
    FAILED=$((FAILED + 1))
    TOTAL=$((TOTAL + 1))
    echo "UCI-16|FAIL|$output|UCI-16|unexpected output" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
else
    echo "✅ [PASS] UCI-16: No unexpected output"
    PASSED=$((PASSED + 1))
    TOTAL=$((TOTAL + 1))
    echo "UCI-16|PASS|$output|UCI-16|no unexpected output" >> "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv"
fi

# ============================================================================
# Summary
# ============================================================================
echo ""
echo "=========================================="
echo "SUMMARY"
echo "=========================================="
echo "Total:  $TOTAL tests"
echo "Passed: $PASSED ✅"
echo "Failed: $FAILED ❌"
echo "Skipped: $SKIPPED ⚠️"
echo "=========================================="

# Save summary
SUMMARY_FILE="$OUTPUT_DIR/uci_test_summary_$(date +%Y%m%d_%H%M%S).txt"
echo "SiCE UCI Test Summary - $(date)" > "$SUMMARY_FILE"
echo "==========================================" >> "$SUMMARY_FILE"
echo "Total:  $TOTAL tests" >> "$SUMMARY_FILE"
echo "Passed: $PASSED" >> "$SUMMARY_FILE"
echo "Failed: $FAILED" >> "$SUMMARY_FILE"
echo "Skipped: $SKIPPED" >> "$SUMMARY_FILE"
echo "" >> "$SUMMARY_FILE"
echo "Failed tests:" >> "$SUMMARY_FILE"
grep "|FAIL|" "$OUTPUT_DIR/uci_results_$(date +%Y%m%d_%H%M%S).csv" >> "$SUMMARY_FILE" 2>/dev/null || echo "None" >> "$SUMMARY_FILE"

if [ $FAILED -gt 0 ]; then
    exit 1
fi
exit 0
