#!/bin/bash
# Skript für vollständige Coverage-Messung
# Erstellt von: Mistral Vibe (QA-Agent)
# Datum: 2025-12-21
# 
# Verwendung:
#   bash tests/run_full_coverage.sh
#
# Das Skript:
#   1. Erstellt Coverage-Build in build-coverage/
#   2. Führt alle Tests mit Coverage-Flags aus
#   3. Generiert Coverage-Report
#   4. Löscht build-coverage/ nach der Ausführung
#
# Build-Ordner: build-coverage/ (Konvention: build-<zweck>)
# Siehe README.md für Details zur Build-Ordner-Konvention

set -e

# Projektverzeichnis (relativ zum Skript)
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$PROJECT_DIR/build-coverage"

# Funktion zum Aufräumen (auch bei Fehlern)
cleanup() {
  echo ""
  echo "=========================================="
  echo "Cleanup: Lösche build-coverage/"
  echo "=========================================="
  cd "$PROJECT_DIR"
  rm -rf "$BUILD_DIR"
  echo "✅ build-coverage/ gelöscht"
}

# Trap für Exit-Signale (auch bei Fehlern)
trap cleanup EXIT INT TERM

# Info ausgeben
echo "=========================================="
echo "SiCE - Vollständige Coverage-Messung"
echo "=========================================="
echo "Projekt: $PROJECT_DIR"
echo "Build-Ordner: $BUILD_DIR"
echo ""

# 1. Coverage-Build erstellen
echo "📦 Step 1/4: Erstelle Coverage-Build..."
echo "------------------------------------------"
cd "$PROJECT_DIR"
cmake -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_FLAGS="--coverage -fprofile-arcs -fprofile-abs-path"
cmake --build "$BUILD_DIR" --config Debug --target sice --parallel
echo "✅ Coverage-Build erstellt"
echo ""

# 2. Alle Tests mit Coverage ausführen
echo "🧪 Step 2/4: Führe alle Tests mit Coverage aus..."
echo "------------------------------------------"

# Liste aller Test-Suiten (angepasst an neue Verzeichnisstruktur)
TEST_SUITES=(
  "core/cli/run_all_cli_tests.sh"
  "core/cli/run_all_arg_tests.sh"
  "core/cli/run_all_err_tests.sh"
  "core/uci/run_all_uci_tests.sh"
  "core/uci/run_all_uci_ext_tests.sh"
  "core/uci/run_all_uci_14_15_tests.sh"
  "core/search/run_all_src_tests.sh"
  "core/eval/run_all_evl_tests.sh"
  "core/draw/run_all_draw_tests.sh"
  "features/book/core/run_all_book_tests.sh"
  "features/chess960/run_all_c960_tests.sh"
  "features/syzygy/run_all_syzygy_tests.sh"
  "features/bitbases/run_all_bitbases_tests.sh"
  "tools/run_all_tool_tests.sh"
  "core/perft/test_perft.sh"
  "features/fingerprint/run_all_fp_tests.sh"
  "features/book/from_pgn/run_all_pgn_tests.sh"
  "features/book/learning/run_all_bl_tests.sh"
  "features/annotate/run_all_annotate_tests.sh"
  "features/montecarlo/run_all_mc_tests.sh"
  "features/xboard/run_all_xboard_tests.sh"
  "tools/spsa/run_all_spsa_tests.sh"
  "validation/hash/run_all_hash_tests.sh"
  "core/build/run_all_build_tests.sh"
  "tools/tuner/run_all_tuner_tests.sh"
)

cd "$BUILD_DIR"
SICE_ENGINE="$PWD/sice"
SICE_PROJECT_DIR="$PROJECT_DIR"

PASS=0
FAIL=0
TOTAL=0

for test_script in "${TEST_SUITES[@]}"; do
  TOTAL=$((TOTAL + 1))
  test_name=$(basename "$test_script")
  
  echo "--- $test_name ---"
  
  if [ -f "$PROJECT_DIR/tests/$test_script" ]; then
    if bash "$PROJECT_DIR/tests/$test_script" 2>&1; then
      echo "✅ PASS: $test_name"
      PASS=$((PASS + 1))
    else
      echo "❌ FAIL: $test_name"
      FAILED=$((FAIL + 1))
    fi
  else
    echo "⚠️  SKIP: $test_script (not found)"
  fi
  echo ""
done

echo "Zusammenfassung: $PASS/$TOTAL Tests bestanden"
echo ""

# 3. Coverage-Report generieren
echo "📊 Step 3/4: Generiere Coverage-Report..."
echo "------------------------------------------"
cd "$BUILD_DIR"
lcov --capture --directory . --output-file coverage.info
lcov --remove coverage.info '*/tests/*' '*/.github/*' '*/third_party/*' '*/usr/*' -o coverage_filtered.info
genhtml coverage_filtered.info --output-directory coverage_report
echo "✅ Coverage-Report generiert"
echo ""

# 4. Report-Informationen ausgeben
echo "=========================================="
echo "📈 Coverage-Ergebnisse"
echo "=========================================="
cd "$BUILD_DIR"
lcov --list coverage_filtered.info | head -5
echo ""
echo "📁 Report-Dateien:"
echo "   - HTML-Report: $BUILD_DIR/coverage_report/index.html"
echo "   - Coverage-Daten: $BUILD_DIR/coverage_filtered.info"
echo "   - Coverage-Info: $BUILD_DIR/coverage.info"
echo ""
echo "💡 Tipp: Öffne den Report mit:"
echo "   open $BUILD_DIR/coverage_report/index.html"
echo ""

# 5. Automatisches Cleanup (durch trap)
echo "⏳ Warte auf Cleanup..."
