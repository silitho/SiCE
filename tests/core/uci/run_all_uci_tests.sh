#!/bin/bash
# SiCE - Run ALL UCI Tests
# Integration aller individuellen UCI-Testskripte für bessere Code Coverage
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
echo "SiCE - ALLE UCI-Tests"
echo "=========================================="
echo "Engine: $SICE_ENGINE"
echo "Verzeichnis: $CDIR"
echo ""

TOTAL=0
PASSED=0
FAILED=0
SKIPPED=0

echo ""
echo "📋 Grundlegende UCI-Tests (UCI-01 bis UCI-16)"
echo "------------------------------------------"

# UCI-01, UCI-02, UCI-10
if [ -f "test_uci_basic.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- UCI Basic Tests (UCI-01, UCI-02, UCI-10) ---"
    if bash test_uci_basic.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_uci_basic.sh nicht gefunden - ÜBERSPRUNGEN"
fi

# UCI-03, UCI-04, UCI-05, UCI-06, UCI-08, UCI-11, UCI-12, UCI-13, UCI-16
if [ -f "test_uci_complete.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- UCI Complete Tests (UCI-03-09, UCI-11-13, UCI-16) ---"
    if bash test_uci_complete.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_uci_complete.sh nicht gefunden - ÜBERSPRUNGEN"
fi

# UCI-14: info currmove
if [ -f "test_uci_14_currmove.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- UCI-14: info currmove Ausgabe ---"
    if bash test_uci_14_currmove.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_uci_14_currmove.sh nicht gefunden - ÜBERSPRUNGEN"
fi

# UCI-15: Unbekannte Befehle
if [ -f "test_uci_15_unknown.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- UCI-15: Unbekannte Befehle ---"
    if bash test_uci_15_unknown.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_uci_15_unknown.sh nicht gefunden - ÜBERSPRUNGEN"
fi

echo ""
echo "📋 MultiPV & Ponder Tests"
echo "------------------------------------------"

# SRC-09: MultiPV
if [ -f "test_multipv_ponder.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- MultiPV & Ponder (SRC-09) ---"
    if bash test_multipv_ponder.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_multipv_ponder.sh nicht gefunden - ÜBERSPRUNGEN"
fi

echo ""
echo "📋 EXT UCI-Tests"
echo "------------------------------------------"

# EXT-40: Analysemodus
if [ -f "test_ext_40_analyse_mode.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- EXT-40: Analysemodus ---"
    if bash test_ext_40_analyse_mode.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_ext_40_analyse_mode.sh nicht gefunden - ÜBERSPRUNGEN"
fi

# EXT-49: Analyseoptionen
if [ -f "test_ext_49_analyse_options.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- EXT-49: Analyseoptionen ---"
    if bash test_ext_49_analyse_options.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_ext_49_analyse_options.sh nicht gefunden - ÜBERSPRUNGEN"
fi

# EXT-53: Personality Auswahlliste
if [ -f "test_ext_53_personality.sh" ]; then
    TOTAL=$((TOTAL + 1))
    echo "--- EXT-53: Personality Auswahlliste ---"
    if bash test_ext_53_personality.sh 2>&1; then
        PASSED=$((PASSED + 1))
        echo "✅ BESTANDEN"
    else
        FAILED=$((FAILED + 1))
        echo "❌ FEHLGESCHLAGEN"
    fi
else
    SKIPPED=$((SKIPPED + 1))
    echo "⚠️  test_ext_53_personality.sh nicht gefunden - ÜBERSPRUNGEN"
fi

echo ""
echo "=========================================="
echo "Zusammenfassung - ALLE UCI-Tests"
echo "=========================================="
echo "Gesamt:     $TOTAL"
echo "Bestanden:  $PASSED"
echo "Fehlgeschlagen: $FAILED"
echo "Übersprungen: $SKIPPED"
echo ""

if [ $FAILED -eq 0 ] && [ $PASSED -gt 0 ]; then
    echo "✅ ALLE UCI-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED -gt 0 ]; then
    echo "❌ $FAILED TEST(S) FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  KEINE TESTS AKTIVIERT"
    exit 0
fi
