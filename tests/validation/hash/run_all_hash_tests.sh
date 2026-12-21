#!/bin/bash
# SiCE - Run ALL Hash Tests
# Integration aller Hash-bezogenen Testskripte für bessere Code Coverage
# Erstellt von: Mistral Vibe (QA-Agent)
# Datum: 2025-12-21

CDIR="$(cd "$(dirname "$0")" && pwd)"
cd "$CDIR"

# SiCE Engine Pfad
SICE_ENGINE="${SICE_ENGINE:-../../SiCE}"
if [ ! -x "$SICE_ENGINE" ]; then
    echo "❌ SiCE Engine nicht gefunden: $SICE_ENGINE"
    echo "   Bitte SICE_ENGINE Umgebungsvariable setzen oder Engine kompilieren"
    exit 1
fi

echo "=========================================="
echo "SiCE - ALLE Hash-Tests"
echo "=========================================="
echo "Engine: $SICE_ENGINE"
echo "Verzeichnis: $CDIR"
echo ""

TOTAL=0
PASSED=0
FAILED=0
SKIPPED=0

echo ""
echo "📋 CLI Hash-Tests"
echo "------------------------------------------"

# test_arg_03_hash.sh - CLI Hash Argument Test (ARG-03)
if [ -f "../cli/test_arg_03_hash.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- ARG-03: Hash-Option Test ---"
    if bash ../cli/test_arg_03_hash.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  ../cli/test_arg_03_hash.sh nicht gefunden - ÜBERSPRUNGEN"
fi

echo ""
echo "📋 Fingerprint Hash-Tests"
echo "------------------------------------------"

# test_fp_01_hash.sh - Fingerprint Hash Test (EXT-52)
if [ -f "../fingerprint/test_fp_01_hash.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- FP-01: Fingerprint Hash Test (EXT-52) ---"
    if bash ../fingerprint/test_fp_01_hash.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  ../fingerprint/test_fp_01_hash.sh nicht gefunden - ÜBERSPRUNGEN"
fi

# Falls es ein run_all_fp_tests.sh gibt, führe es aus
if [ -f "../fingerprint/run_all_fp_tests.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- Alle Fingerprint Tests ---"
    if bash ../fingerprint/run_all_fp_tests.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  ../fingerprint/run_all_fp_tests.sh nicht gefunden - ÜBERSPRUNGEN"
fi

echo ""
echo "📋 Persistenter Hash (EXT-12)"
echo "------------------------------------------"

# Falls es EXT-12 Tests gibt
if [ -d "../hash" ]; then
    for test_file in ../hash/test_ext_12*.sh; do
        if [ -f "$test_file" ]; then
            TOTAL=$((TOTAL + 1))
            test_name=$(basename "$test_file")
            echo "--- $test_name ---"
            if bash "$test_file" 2>&1; then
                PASSED=$((PASSED + 1))
                echo "✅ BESTANDEN"
            else
                FAILED=$((FAILED + 1))
                echo "❌ FEHLGESCHLAGEN"
            fi
        fi
    done
fi

echo ""
echo "=========================================="
echo "Zusammenfassung - ALLE Hash-Tests"
echo "=========================================="
echo "Gesamt:     $TOTAL"
echo "Bestanden:  $PASSED"
echo "Fehlgeschlagen: $FAILED"
echo "Übersprungen: $SKIPPED"
echo ""

if [ $FAILED -eq 0 ] && [ $PASSED -gt 0 ]; then
    echo "✅ ALLE HASH-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED -gt 0 ]; then
    echo "❌ $FAILED TEST(S) FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  KEINE TESTS AKTIVIERT"
    exit 0
fi
