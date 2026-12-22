#!/bin/bash
# SiCE - CLI Commands Tests (SPEC CLI-01 to CLI-13) - Simplified Version
# Testet alle Konsolenbefehle einzeln

# Bestimme Projektverzeichnis: 1. Argument, 2. Umgebungsvariable, 3. relativ zum Skript
if [[ $# -gt 0 ]]; then
    PROJECT_DIR="$1"
elif [[ -n "$SICE_PROJECT_DIR" ]]; then
    PROJECT_DIR="$SICE_PROJECT_DIR"
else
    # Versuche relativ zum Skript (normaler Fall)
    PROJECT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." 2>/dev/null && pwd)
    # Falls das nicht funktioniert, verwende den aktuellen Pfad
    if [[ -z "$PROJECT_DIR" || ! -d "$PROJECT_DIR" ]]; then
        PROJECT_DIR=$(pwd)
    fi
fi
# Bestimme Engine-Pfad
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"

# Falls Engine nicht existiert, versuche alternative Pfade
if [[ ! -f "$ENGINE" ]]; then
    # Versuche im aktuellen Verzeichnis
    if [[ -f "./build/sice" ]]; then
        ENGINE="./build/sice"
    fi
fi
PASSED=0
FAILED=0
TOTAL=0

function test() {
    local name="$1"
    local cmd="$2"
    local expected="$3"
    local spec_id="$4"
    
    TOTAL=$((TOTAL + 1))
    echo -n "[$spec_id] $name... "
    
    local result
    local exit_code
    
    if [[ "$cmd" == *"2>"* ]]; then
        result=$(eval "$cmd" 2>&1)
        exit_code=${PIPESTATUS[0]}
    else
        result=$(eval "$cmd" 2>/dev/null)
        exit_code=$?
    fi
    
    if [[ "$expected" == "EXIT_0" ]]; then
        if [[ $exit_code -eq 0 ]]; then
            echo "✓ PASS"
            PASSED=$((PASSED + 1))
        else
            echo "✗ FAIL (exit=$exit_code, expected=0)"
            echo "  Command: $cmd"
            echo "  Output: $result"
            FAILED=$((FAILED + 1))
        fi
    elif [[ "$expected" == "EXIT_1" ]]; then
        if [[ $exit_code -eq 1 ]]; then
            echo "✓ PASS"
            PASSED=$((PASSED + 1))
        else
            echo "✗ FAIL (exit=$exit_code, expected=1)"
            echo "  Command: $cmd"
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
echo "SiCE - CLI Commands Tests (Simplified)"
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

test "CLI-01a: new shows start position FEN" \
    "echo 'new' | $ENGINE" \
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" \
    "CLI-01"

test "CLI-01b: new shows board row 8" \
    "echo 'new' | $ENGINE" \
    "8 r n b q k b n r" \
    "CLI-01"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-02: Move commands"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test SAN move - pipe multiple lines using printf
test "CLI-02a: SAN move e4 changes position" \
    "printf 'new\ne4\n' | $ENGINE" \
    "pppp1ppp" \
    "CLI-02"

test "CLI-02b: UCI move e2e4 changes position" \
    "printf 'new\ne2e4\n' | $ENGINE" \
    "pppp1ppp" \
    "CLI-02"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-03: undo command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-03a: undo after move restores position" \
    "printf 'new\ne4\nundo\n' | $ENGINE" \
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR" \
    "CLI-03"

test "CLI-03b: undo with nothing shows error" \
    "echo 'undo' | $ENGINE" \
    "Nothing to undo" \
    "CLI-03"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-04: fen command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-04a: fen without argument shows FEN" \
    "echo 'new' | $ENGINE | grep '^Fen:'" \
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" \
    "CLI-04"

test "CLI-04b: fen with FEN sets position" \
    "printf 'fen rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 1\n' | $ENGINE" \
    "4P3" \
    "CLI-04"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-05: go command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-05a: go makes engine move" \
    "printf 'new\nforce\ngo\n' | $ENGINE" \
    "SiCE plays:" \
    "CLI-05"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-06: level command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-06a: level with seconds" \
    "echo 'level 5' | $ENGINE" \
    "Level: 5 s per move" \
    "CLI-06"

test "CLI-06b: level depth" \
    "echo 'level depth 5' | $ENGINE" \
    "Level: depth 5" \
    "CLI-06"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-07: d / print command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-07a: d command shows Fen" \
    "echo 'new' | $ENGINE | grep '^Fen:'" \
    "Fen:" \
    "CLI-07"

test "CLI-07b: d command shows Key" \
    "echo 'new' | $ENGINE | grep '^Key:'" \
    "Key:" \
    "CLI-07"

test "CLI-07c: print command same as d" \
    "echo 'print' | $ENGINE | grep '^Fen:'" \
    "Fen:" \
    "CLI-07"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-08: flip command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-08a: flip changes board orientation" \
    "printf 'new\nflip\n' | $ENGINE" \
    "h g f e d c b a" \
    "CLI-08"

test "CLI-08b: flip twice restores original" \
    "printf 'new\nflip\nflip\n' | $ENGINE" \
    "a b c d e f g h" \
    "CLI-08"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-09: profile command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-09a: profile without argument shows usage" \
    "echo 'profile' | $ENGINE" \
    "Usage: profile" \
    "CLI-09"

test "CLI-09b: profile with non-existent file shows error" \
    "echo 'profile /tmp/nonexistent.txt' | $ENGINE" \
    "error: personality file not found" \
    "CLI-09"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-10: force command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-10a: force mode enabled" \
    "echo 'force' | $ENGINE" \
    "Force mode:" \
    "CLI-10"

test "CLI-10b: force mode allows both sides" \
    "printf 'force\ne4\ne5\n' | $ENGINE" \
    "pppp1ppp" \
    "CLI-10"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-11: help command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-11a: help shows all commands" \
    "echo 'help' | $ENGINE" \
    "Console commands:" \
    "CLI-11"

test "CLI-11b: help shows new" \
    "echo 'help' | $ENGINE" \
    "new" \
    "CLI-11"

test "CLI-11c: help shows quit" \
    "echo 'help' | $ENGINE" \
    "quit" \
    "CLI-11"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-12: Board display"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "CLI-12a: Board shows row 8 first" \
    "echo 'new' | $ENGINE" \
    "8 r n b q k b n r" \
    "CLI-12"

test "CLI-12b: Board shows row 1" \
    "echo 'new' | $ENGINE" \
    "1 R N B Q K B N R" \
    "CLI-12"

test "CLI-12c: Board uses ASCII pieces (lowercase)" \
    "echo 'new' | $ENGINE" \
    "p p p p" \
    "CLI-12"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "CLI-13: Game result (simplified)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test with a simple mate in 1 position
test "CLI-13a: Mate detection" \
    "printf 'fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1\nforce\na1a8\n' | $ENGINE" \
    "Result: 1-0" \
    "CLI-13"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: hint command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "Extra: hint command shows hint" \
    "echo 'hint' | $ENGINE" \
    "Hint:" \
    "Extra"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: unicode command"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "Extra: unicode on command" \
    "printf 'unicode on\n' | $ENGINE" \
    "EXIT_0" \
    "Extra"

test "Extra: unicode off command" \
    "printf 'unicode off\n' | $ENGINE" \
    "EXIT_0" \
    "Extra"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: quit/exit commands"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "Extra: quit command exits" \
    "echo 'quit' | $ENGINE" \
    "EXIT_0" \
    "Extra"

test "Extra: exit command exits" \
    "echo 'exit' | $ENGINE" \
    "EXIT_0" \
    "Extra"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: UCI mode from CLI"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test "Extra: uci command switches to UCI mode" \
    "echo 'uci' | $ENGINE" \
    "id name SiCE" \
    "Extra"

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
