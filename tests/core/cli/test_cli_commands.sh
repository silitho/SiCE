#!/bin/bash
# SiCE - CLI Commands Tests (SPEC CLI-01 to CLI-13)
# Testet alle Konsolenbefehle

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)}"
ENGINE="$PROJECT_DIR/build/sice"
PASSED=0
FAILED=0
TOTAL=0

function test_cli() {
    local name="$1"
    local input="$2"
    local expected="$3"
    local spec_id="$4"
    
    TOTAL=$((TOTAL + 1))
    echo -n "[$spec_id] $name... "
    
    local result
    local exit_code
    
    # For CLI commands, we pipe input to the engine
    result=$(printf "%s" "$input" | $ENGINE 2>&1)
    exit_code=${PIPESTATUS[0]}
    
    if [[ "$expected" == "EXIT_0" ]]; then
        if [[ $exit_code -eq 0 ]]; then
            echo "✓ PASS"
            PASSED=$((PASSED + 1))
        else
            echo "✗ FAIL (exit=$exit_code, expected=0)"
            echo "  Input: $input"
            echo "  Output: $result"
            FAILED=$((FAILED + 1))
        fi
    elif [[ "$expected" == "EXIT_1" ]]; then
        if [[ $exit_code -eq 1 ]]; then
            echo "✓ PASS"
            PASSED=$((PASSED + 1))
        else
            echo "✗ FAIL (exit=$exit_code, expected=1)"
            echo "  Input: $input"
            echo "  Output: $result"
            FAILED=$((FAILED + 1))
        fi
    elif [[ "$result" == *"$expected"* ]]; then
        echo "✓ PASS"
        PASSED=$((PASSED + 1))
    else
        echo "✗ FAIL"
        echo "  Expected: $expected"
        echo "  Got: $result"
        FAILED=$((FAILED + 1))
    fi
}

echo "=============================================="
echo "SiCE - CLI Commands Tests"
echo "=============================================="
echo "Engine: $ENGINE"
echo ""

if [[ ! -f "$ENGINE" ]]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-01: new command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-01a: new shows board" \
    "new" \
    "8 r n b q k b n r" \
    "CLI-01"

test_cli "CLI-01b: new sets start position" \
    "new" \
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" \
    "CLI-01"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-02: Move commands (SAN and UCI)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-02a: SAN move e4" \
    "new
e4" \
    "8 r n b q k b n r" \
    "CLI-02"

test_cli "CLI-02b: UCI move e2e4" \
    "new
e2e4" \
    "8 r n b q k b n r" \
    "CLI-02"

test_cli "CLI-02c: SAN move Nf3" \
    "new
Nf3" \
    "7 r n b q k b n r" \
    "CLI-02"

test_cli "CLI-02d: UCI move g1f3" \
    "new
g1f3" \
    "7 r n b q k b n r" \
    "CLI-02"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-03: undo command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-03a: undo after move" \
    "new
e4
undo" \
    "8 r n b q k b n r" \
    "CLI-03"

test_cli "CLI-03b: undo with nothing to undo" \
    "new
undo" \
    "Nothing to undo" \
    "CLI-03"

test_cli "CLI-03c: double undo" \
    "new
e4
undo
undo" \
    "Nothing to undo" \
    "CLI-03"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-04: fen command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-04a: fen without argument shows FEN" \
    "new
fen" \
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" \
    "CLI-04"

test_cli "CLI-04b: fen with FEN sets position" \
    "fen rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 1" \
    "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq -" \
    "CLI-04"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-05: go command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-05a: go makes engine move" \
    "new
force
go" \
    "SiCE plays:" \
    "CLI-05"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-06: level command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-06a: level with seconds" \
    "new
level 5" \
    "Level: 5 s per move" \
    "CLI-06"

test_cli "CLI-06b: level depth" \
    "new
level depth 5" \
    "Level: depth 5" \
    "CLI-06"

test_cli "CLI-06c: level depth with invalid value" \
    "new
level depth" \
    "Usage: level" \
    "CLI-06"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-07: d / print command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-07a: d command shows board" \
    "new
d" \
    "Fen:" \
    "CLI-07"

test_cli "CLI-07b: d command shows key" \
    "new
d" \
    "Key:" \
    "CLI-07"

test_cli "CLI-07c: print command same as d" \
    "new
print" \
    "Fen:" \
    "CLI-07"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-08: flip command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-08a: flip changes board orientation" \
    "new
flip" \
    "8 h g f e d c b a" \
    "CLI-08"

test_cli "CLI-08b: flip twice restores original" \
    "new
flip
flip" \
    "8 a b c d e f g h" \
    "CLI-08"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-09: profile command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-09a: profile without argument shows usage" \
    "new
profile" \
    "Usage: profile" \
    "CLI-09"

test_cli "CLI-09b: profile with non-existent file" \
    "new
profile /tmp/nonexistent.txt" \
    "error: personality file not found" \
    "CLI-09"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-10: force command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-10a: force mode enabled" \
    "new
force" \
    "Force mode:" \
    "CLI-10"

test_cli "CLI-10b: force mode allows both sides" \
    "new
force
e4
e5" \
    "8 r n b q k b n r" \
    "CLI-10"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-11: help command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-11a: help shows all commands" \
    "new
help" \
    "Console commands:" \
    "CLI-11"

test_cli "CLI-11b: help shows new" \
    "new
help" \
    "new" \
    "CLI-11"

test_cli "CLI-11c: help shows quit" \
    "new
help" \
    "quit" \
    "CLI-11"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-12: Board display"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "CLI-12a: Board shows row 8 first" \
    "new
d" \
    "8 r n b q k b n r" \
    "CLI-12"

test_cli "CLI-12b: Board shows row 1 last" \
    "new
d" \
    "1 R N B Q K B N R" \
    "CLI-12"

test_cli "CLI-12c: Board uses ASCII pieces" \
    "new
d" \
    "r n b q k b n r" \
    "CLI-12"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-13: Game result"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test mate situation - need to find a mate in 1 position
# Using position: rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1
test_cli "CLI-13a: Checkmate detection" \
    "fen rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 0 1
force
f3g1" \
    "Result: 1-0" \
    "CLI-13"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: hint command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "EXT-01: hint command" \
    "new
hint" \
    "Hint:" \
    "EXT-01"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: analyze command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test analyze - should show analysis output (we can't easily test infinite output)
test_cli "EXT-02: analyze command starts" \
    "new
analyze
exit" \
    "Analysis started" \
    "EXT-02"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: unicode command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "EXT-03: unicode on" \
    "new
unicode on
d" \
    "8" \
    "EXT-03"

test_cli "EXT-04: unicode off" \
    "new
unicode off
d" \
    "r n b q k b n r" \
    "EXT-04"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: quit/exit commands"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "EXT-05: quit command" \
    "new
quit" \
    "EXIT_0" \
    "EXT-05"

test_cli "EXT-06: exit command" \
    "new
exit" \
    "EXIT_0" \
    "EXT-06"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: UCI mode from CLI"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_cli "EXT-07: uci command switches to UCI mode" \
    "new
uci" \
    "id name SiCE" \
    "EXT-07"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Teststatistik"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Gesamt: $TOTAL Tests"
echo "Bestanden: $PASSED ✓"
echo "Fehlgeschlagen: $FAILED ✗"
echo ""

if [[ $FAILED -gt 0 ]]; then
    echo "❌ SOME TESTS FAILED"
    exit 1
else
    echo "✅ ALL TESTS PASSED"
    exit 0
fi
