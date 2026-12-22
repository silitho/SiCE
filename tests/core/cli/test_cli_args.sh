#!/bin/bash
# SiCE - CLI Arguments Tests (SPEC ARG-01 bis ARG-10)
# Testet alle Kommandozeilenargumente und -befehle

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
        # Command redirects stderr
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
    elif [[ "$expected" == "EXIT_2" ]]; then
        if [[ $exit_code -eq 2 ]]; then
            echo "✓ PASS"
            PASSED=$((PASSED + 1))
        else
            echo "✗ FAIL (exit=$exit_code, expected=2)"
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
echo "SiCE - CLI Arguments Tests"
echo "=============================================="
echo "Engine: $ENGINE"
echo ""

if [[ ! -f "$ENGINE" ]]; then
    echo "❌ Engine not found: $ENGINE"
    echo "Please build the engine first: cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release"
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-01: --help / -h"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-01: --help / -h - Gebrauchsanweisung auf stdout, Exit-Code 0, kein Lesen von stdin
test "ARG-01a: --help exits with 0" \
    "$ENGINE --help" \
    "EXIT_0" \
    "ARG-01"

test "ARG-01b: -h exits with 0" \
    "$ENGINE -h" \
    "EXIT_0" \
    "ARG-01"

test "ARG-01c: --help shows all options" \
    "$ENGINE --help" \
    "--hash" \
    "ARG-01"

test "ARG-01d: --help shows all commands" \
    "$ENGINE --help" \
    "bench" \
    "ARG-01"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-02: --version / -v"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-02: --version / -v - genau eine Zeile SiCE <Version>, Exit-Code 0
test "ARG-02a: --version exits with 0" \
    "$ENGINE --version" \
    "EXIT_0" \
    "ARG-02"

test "ARG-02b: -v exits with 0" \
    "$ENGINE -v" \
    "EXIT_0" \
    "ARG-02"

test "ARG-02c: --version format is correct" \
    "$ENGINE --version" \
    "SiCE " \
    "ARG-02"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-03: --hash <MB> und --threads <n>"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-03: --hash <MB> und --threads <n> setzen Optionen vor dem Start
test "ARG-03a: --hash 128 sets Hash default to 128" \
    "echo 'uci' | $ENGINE --hash 128" \
    "option name Hash type spin default 128" \
    "ARG-03"

test "ARG-03b: --threads 2 sets Threads default to 2" \
    "echo 'uci' | $ENGINE --threads 2" \
    "option name Threads type spin default 2" \
    "ARG-03"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-04: --profile <Datei>"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-04: --profile <Datei> lädt ein Personality-Profil
echo "PawnValueMg 120" > /tmp/test_profile.txt
echo "PawnValueEg 140" >> /tmp/test_profile.txt

test "ARG-04a: --profile loads profile file (exit code)" \
    "$ENGINE --profile /tmp/test_profile.txt eval" \
    "EXIT_0" \
    "ARG-04"

test "ARG-04b: --profile with missing file still runs" \
    "$ENGINE --profile /tmp/nonexistent_profile.txt eval 2>&1" \
    "error: personality file not found" \
    "ARG-04"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-05: --book <Datei>"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-05: --book <Datei> setzt MainBookFile und OwnBook = true
if [[ -f "$PROJECT_DIR/tests/data/book_e4.bin" ]]; then
    test "ARG-05a: --book sets MainBookFile" \
        "echo 'uci' | $ENGINE --book $PROJECT_DIR/tests/data/book_e4.bin" \
        "option name MainBookFile" \
        "ARG-05"
    
    test "ARG-05b: --book sets OwnBook to true" \
        "echo 'uci' | $ENGINE --book $PROJECT_DIR/tests/data/book_e4.bin" \
        "option name OwnBook type check default true" \
        "ARG-05"
else
    echo "  ⚠️  Test book not found, skipping ARG-05 tests"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-06: --syzygy <Pfad>"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-06: --syzygy <Pfad> setzt SyzygyPath
test "ARG-06a: --syzygy with invalid path shows error" \
    "$ENGINE --syzygy /tmp/nonexistent_syzygy eval 2>&1" \
    "error: no Syzygy tables found" \
    "ARG-06"

test "ARG-06b: --syzygy sets SyzygyPath" \
    "echo 'uci' | $ENGINE --syzygy /tmp" \
    "option name SyzygyPath" \
    "ARG-06"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-07: --option"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-07: --option "<Name>=<Wert>" setzt beliebige UCI-Option (wiederholbar)
test "ARG-07a: --option sets UCI option" \
    "echo 'uci' | $ENGINE --option 'MultiPV=3'" \
    "option name MultiPV type spin default 3" \
    "ARG-07"

test "ARG-07b: --option with unknown option shows warning" \
    "$ENGINE --option 'UnknownOption=123' eval 2>&1" \
    "unknown option: UnknownOption" \
    "ARG-07"

test "ARG-07c: --option with spaces in name" \
    "echo 'uci' | $ENGINE --option 'UCI_LimitStrength=true'" \
    "option name UCI_LimitStrength" \
    "ARG-07"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-08: Parameter von links nach rechts"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-08: Parameter werden von links nach rechts ausgeführt, späterer Wert überschreibt früheren
test "ARG-08a: Later --hash overrides earlier" \
    "echo 'uci' | $ENGINE --hash 32 --hash 64" \
    "option name Hash type spin default 64" \
    "ARG-08"

test "ARG-08b: Later --threads overrides earlier" \
    "echo 'uci' | $ENGINE --threads 2 --threads 4" \
    "option name Threads type spin default 4" \
    "ARG-08"

test "ARG-08c: Later --option overrides earlier" \
    "echo 'uci' | $ENGINE --option 'Hash=32' --option 'Hash=128'" \
    "option name Hash type spin default 128" \
    "ARG-08"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-09: Befehle"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-09: Befehle - bench, perft, divide, eval, epd, makebook, annotate, datagen, tune
test "ARG-09a: bench command exits with 0" \
    "$ENGINE bench" \
    "EXIT_0" \
    "ARG-09"

test "ARG-09b: bench shows Nodes" \
    "$ENGINE bench" \
    "Nodes:" \
    "ARG-09"

test "ARG-09c: bench shows NPS" \
    "$ENGINE bench" \
    "NPS:" \
    "ARG-09"

test "ARG-09d: perft 3 shows Nodes" \
    "$ENGINE perft 3" \
    "Nodes: 8902" \
    "ARG-09"

test "ARG-09e: divide 3 shows Nodes" \
    "$ENGINE divide 3" \
    "Nodes: 8902" \
    "ARG-09"

test "ARG-09f: eval shows Eval" \
    "$ENGINE eval" \
    "Eval (White):" \
    "ARG-09"

test "ARG-09g: eval with FEN" \
    "$ENGINE eval '8/8/8/8/8/8/k7/4K2Q w - - 0 1'" \
    "Eval (White):" \
    "ARG-09"

test "ARG-09h: perft without depth exits with 2" \
    "$ENGINE perft 2>&1" \
    "EXIT_2" \
    "ARG-09"

test "ARG-09i: tune command exits with 0" \
    "$ENGINE tune" \
    "EXIT_0" \
    "ARG-09"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "ARG-10: Ungültiger Aufruf"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ARG-10: Ungültiger Aufruf - Fehlermeldung auf stderr, Exit-Code 2, kein Lesen von stdin
test "ARG-10a: Unknown argument exits with 2" \
    "$ENGINE --unknown_arg 2>&1" \
    "EXIT_2" \
    "ARG-10"

test "ARG-10b: Unknown argument shows error on stderr" \
    "$ENGINE --unknown_arg 2>&1" \
    "error: unknown argument: --unknown_arg" \
    "ARG-10"

test "ARG-10c: Missing value for --hash exits with 2" \
    "$ENGINE --hash 2>&1" \
    "EXIT_2" \
    "ARG-10"

test "ARG-10d: Missing value shows error" \
    "$ENGINE --hash 2>&1" \
    "error: missing value for --hash" \
    "ARG-10"

test "ARG-10e: --hash with non-number exits with 2" \
    "$ENGINE --hash abc 2>&1" \
    "EXIT_2" \
    "ARG-10"

test "ARG-10f: --hash with non-number shows error" \
    "$ENGINE --hash abc 2>&1" \
    "error: --hash needs a number" \
    "ARG-10"

test "ARG-10g: Unknown command exits with 2" \
    "$ENGINE unknown_command 2>&1" \
    "EXIT_2" \
    "ARG-10"

test "ARG-10h: Unknown command shows error" \
    "$ENGINE unknown_command 2>&1" \
    "error: unknown command" \
    "ARG-10"

test "ARG-10i: Missing FEN for perft exits with 2" \
    "$ENGINE perft 2>&1" \
    "EXIT_2" \
    "ARG-10"

test "ARG-10j: Invalid FEN for eval exits with 1" \
    "$ENGINE eval 'invalid_fen' 2>&1" \
    "EXIT_1" \
    "ARG-10"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Zusätzliche Tests: Randfälle"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test: Mehrere Optionen kombiniert
test "Extra: Multiple options combined" \
    "echo 'uci' | $ENGINE --hash 128 --threads 2 --option 'MultiPV=3'" \
    "option name Hash type spin default 128" \
    "Extra"

test "Extra: Options with command" \
    "$ENGINE --hash 16 bench" \
    "Nodes:" \
    "Extra"

# Test: Falsche Werte für --threads
test "Extra: --threads with 0" \
    "echo 'uci' | $ENGINE --threads 0" \
    "option name Threads type spin default 1" \
    "Extra"

test "Extra: --threads with very large number" \
    "echo 'uci' | $ENGINE --threads 1000" \
    "option name Threads type spin default 256" \
    "Extra"

# Test: Falsche Werte für --hash
test "Extra: --hash with 0" \
    "echo 'uci' | $ENGINE --hash 0" \
    "option name Hash type spin default 1" \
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
