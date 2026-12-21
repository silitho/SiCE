#!/bin/bash
# SiCE - Run ALL Suite Tests
# Führt alle run_all_*.sh Skripte aus den Test-Unterverzeichnissen aus
# für maximale Code Coverage
# Erstellt von: Mistral Vibe (QA-Agent)
# Datum: 2025-12-21

CDIR="$(cd "$(dirname "$0")" && pwd)"
cd "$CDIR"

# SiCE Engine Pfad
PROJECT_DIR="$(cd "$CDIR/.." && pwd)"
SICE_ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
if [ ! -x "$SICE_ENGINE" ]; then
    echo "❌ SiCE Engine nicht gefunden: $SICE_ENGINE"
    echo "   Bitte SICE_ENGINE Umgebungsvariable setzen oder Engine kompilieren"
    exit 1
fi

echo "=========================================="
echo "SiCE - ALLE Suite-Tests (run_all_*.sh)"
echo "=========================================="
echo "Engine: $SICE_ENGINE"
echo "Verzeichnis: $CDIR"
echo ""

TOTAL=0
PASSED=0
FAILED=0
SKIPPED=0

# Array aller Test-Verzeichnisse mit run_all_*.sh Skripten (relative zu $CDIR)
declare -a TEST_DIRS=(
    "core/cli"
    "core/perft"
    "core/uci"
    "core/eval"
    "core/search"
    "core/profile"
    "core/hash"
    "features/book/core"
    "features/book/learning"
    "features/book/from_pgn"
    "features/syzygy"
    "features/chess960"
    "features/fingerprint"
    "features/bitbases"
    "features/epd"
    "features/annotate"
    "features/position_learning"
    "features/swindle"
    "features/strength"
    "features/montecarlo"
    "features/xboard"
    "validation/security/tests/static_analysis"
    "validation/security/tests/valgrind"
    "validation/security/tests/concurrency"
    "tools/fuzz"
    "tools/tuner"
    "performance"
)

echo ""
echo "📋 Durchsuche Verzeichnisse nach run_all_*.sh Skripten..."
echo "------------------------------------------"

for dir in "${TEST_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        # Suche nach allen run_all_*.sh Skripten im Verzeichnis
        for runner in "$dir"/run_all_*.sh; do
            if [ -f "$runner" ]; then
                TOTAL=$((TOTAL + 1))
                echo "--- $runner ---"
                if SICE_ENGINE="$SICE_ENGINE" bash "$runner" 2>&1; then
                    PASSED=$((PASSED + 1))
                    echo "✅ BESTANDEN"
                else
                    FAILED=$((FAILED + 1))
                    echo "❌ FEHLGESCHLAGEN"
                fi
            fi
        done
    else
        echo "⚠️  Verzeichnis $dir nicht gefunden"
    fi
done

# Auch im Hauptverzeichnis nach run_all_*.sh suchen
for runner in run_all_*.sh; do
    if [ -f "$runner" ] && [ "$runner" != "run_all_suite_tests.sh" ]; then
        TOTAL=$((TOTAL + 1))
        echo "--- $runner ---"
        if SICE_ENGINE="$SICE_ENGINE" bash "$runner" 2>&1; then
            PASSED=$((PASSED + 1))
            echo "✅ BESTANDEN"
        else
            FAILED=$((FAILED + 1))
            echo "❌ FEHLGESCHLAGEN"
        fi
    fi
done

echo ""
echo "=========================================="
echo "Zusammenfassung - ALLE Suite-Tests"
echo "=========================================="
echo "Gesamt:     $TOTAL"
echo "Bestanden:  $PASSED"
echo "Fehlgeschlagen: $FAILED"
echo "Übersprungen: $SKIPPED"
echo ""

if [ $FAILED -eq 0 ] && [ $PASSED -gt 0 ]; then
    echo "✅ ALLE SUITE-TESTS BESTANDEN!"
    echo ""
    echo "💡 Tipp: Für maximale Code Coverage alle individuellen Testskripte ausführen"
    echo "   oder die fehlenden run_all_*.sh Skripte erstellen."
    exit 0
elif [ $FAILED -gt 0 ]; then
    echo "❌ $FAILED TEST(S) FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  KEINE TESTS AKTIVIERT"
    exit 0
fi
