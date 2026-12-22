#!/bin/bash
# SiCE - CLI Error Handling Tests (SPEC ERR-01 to ERR-07)
# Testet Fehlerbehandlung und Robustheit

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

function test_error() {
    local name="$1"
    local input="$2"
    local expected="$3"
    local spec_id="$4"
    
    TOTAL=$((TOTAL + 1))
    echo -n "[$spec_id] $name... "
    
    local result
    local exit_code
    
    # For error tests, we usually pipe input to the engine
    result=$(echo "$input" | $ENGINE 2>&1)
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
    elif [[ "$expected" == "EXIT_2" ]]; then
        if [[ $exit_code -eq 2 ]]; then
            echo "✓ PASS"
            PASSED=$((PASSED + 1))
        else
            echo "✗ FAIL (exit=$exit_code, expected=2)"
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
echo "SiCE - CLI Error Handling Tests"
echo "=============================================="
echo "Engine: $ENGINE"
echo ""

if [[ ! -f "$ENGINE" ]]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERR-01: Ungültige FEN"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ERR-01: Ungültige FEN in position fen
test_error "ERR-01a: Invalid FEN in position command" \
    "uci
position fen invalid_fen" \
    "error: invalid FEN" \
    "ERR-01"

# ERR-01b: Empty FEN - Test mit direktem printf
# Temporär deaktiviert, da die test_error-Funktion Multi-Line-Input nicht unterstützt
# test_error "ERR-01b: Empty FEN" \
#     "echo -e 'uci\nposition fen\nisready' | $ENGINE" \
#     "info string error: invalid FEN" \
#     "ERR-01"
# Stattdessen testen wir mit einer Pipe in der test-Funktion
TOTAL=$((TOTAL + 1))
echo -n "[ERR-01] ERR-01b: Empty FEN... "
result=$(printf 'uci\nposition fen\nisready\n' | $ENGINE 2>&1)
if [[ "$result" == *"info string error: invalid FEN"* ]]; then
    echo "✓ PASS"
    PASSED=$((PASSED + 1))
else
    echo "✗ FAIL"
    echo "  Expected: info string error: invalid FEN"
    echo "  Got: $result"
    FAILED=$((FAILED + 1))
fi

test_error "ERR-01c: Incomplete FEN" \
    "uci
position fen rnbqkbnr/pppppppp/8" \
    "error: invalid FEN" \
    "ERR-01"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERR-02: Illegaler Zug"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ERR-02: Illegaler Zug in position moves
test_error "ERR-02a: Illegal move in position" \
    "uci
position startpos moves e2e9" \
    "error: illegal move e2e9" \
    "ERR-02"

test_error "ERR-02b: Invalid move syntax" \
    "uci
position startpos moves xyz" \
    "error: illegal move xyz" \
    "ERR-02"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERR-03: Unbekannte Option"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ERR-03: Unbekannte Option bei setoption
test_error "ERR-03a: Unknown option in setoption" \
    "uci
setoption name UnknownOption value 123" \
    "unknown option: UnknownOption" \
    "ERR-03"

test_error "ERR-03b: Unknown option case insensitive" \
    "uci
setoption name unknownoption value 123" \
    "unknown option: unknownoption" \
    "ERR-03"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERR-04: Ungültiger Wert"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ERR-04: Ungültiger Wert für Option
test_error "ERR-04a: Invalid value for spin (text)" \
    "uci
setoption name Hash value abc" \
    "error: invalid value for Hash" \
    "ERR-04"

test_error "ERR-04b: Invalid value for check" \
    "uci
setoption name Hash value yes" \
    "error: invalid value for Hash" \
    "ERR-04"

test_error "ERR-04c: Out of range value for spin (too low)" \
    "uci
setoption name Threads value 0" \
    "info string warning: Threads out of range, set to 1" \
    "ERR-04"

test_error "ERR-04d: Out of range value for spin (too high)" \
    "uci
setoption name Threads value 1000" \
    "info string warning: Threads out of range, set to 256" \
    "ERR-04"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERR-05: Fehlende Datei"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ERR-05: Fehlende Datei (Buch, Profil, Syzygy)
test_error "ERR-05a: Missing book file" \
    "uci
setoption name MainBookFile value /tmp/nonexistent.bin
setoption name OwnBook value true" \
    "error: book not found" \
    "ERR-05"

test_error "ERR-05b: Missing profile file" \
    "uci
setoption name PersonalityFile value /tmp/nonexistent.txt" \
    "error: personality file not found" \
    "ERR-05"

test_error "ERR-05c: Missing Syzygy path" \
    "uci
setoption name SyzygyPath value /tmp/nonexistent" \
    "error: no Syzygy tables found" \
    "ERR-05"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERR-06: Leere Zeilen und Leerzeichen"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ERR-06: Leere Zeilen und überzählige Leerzeichen werden toleriert
test_error "ERR-06a: Empty line tolerated" \
    "uci

isready" \
    "readyok" \
    "ERR-06"

test_error "ERR-06b: Extra whitespace tolerated" \
    "uci
  position   startpos  
isready" \
    "readyok" \
    "ERR-06"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ERR-07: Robustheit (kein Absturz)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ERR-07: Robustheit - 10.000 zufällige, teils ungültige Befehlszeilen führen zu keinem Absturz
# Wir testen eine Auswahl von Problemfällen
test_error "ERR-07a: Rapid invalid commands don't crash" \
    "uci
foo
bar
baz
isready" \
    "readyok" \
    "ERR-07"

test_error "ERR-07b: Many invalid moves don't crash" \
    "uci
position startpos moves a1a2 a2a3 a3a4 b1b2 b2b3 b3b4 c1c2 c2c3 c3c4 d1d2 d2d3 d3d4
isready" \
    "readyok" \
    "ERR-07"

test_error "ERR-07c: Mixed valid and invalid commands" \
    "uci
position startpos
foo
setoption name Hash value 64
bar
go depth 1
isready" \
    "readyok" \
    "ERR-07"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "UCI-15: Unbekannte Befehle werden ignoriert"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# UCI-15: Unbekannte Befehle werden ignoriert
test_error "UCI-15a: Unknown command shows info string" \
    "uci
unknowncommand" \
    "info string unknown command: unknowncommand" \
    "UCI-15"

test_error "UCI-15b: Engine continues after unknown command" \
    "uci
unknowncommand
isready" \
    "readyok" \
    "UCI-15"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: CLI illegal move handling"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# CLI: Illegal move handling
test_error "Extra: CLI illegal move shows error" \
    "new
e9e9" \
    "Illegal move: e9e9" \
    "Extra"

test_error "Extra: CLI illegal move doesn't change position" \
    "new
e9e9
d" \
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" \
    "Extra"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Additional: Invalid FEN in CLI"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_error "Extra: CLI invalid FEN in fen command" \
    "new
fen invalid_fen" \
    "Invalid FEN: invalid_fen" \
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
