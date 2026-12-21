#!/bin/bash
# SiCE - Haupt-Testskript für ME-24 (Suche und Bewertung)
# Führt alle SRC- und EVL-Tests aus

cd "$(dirname "$0")"
cd ..

echo "=========================================="
echo "SiCE - ME-24: Suche & Bewertung Tests"
echo "=========================================="
echo ""

echo "🔍 Starte Such-Tests (SRC-01 bis SRC-09)..."
echo ""
bash search/run_all_src_tests.sh
SRC_RESULT=$?
echo ""

echo "🔍 Starte Bewertungs-Tests (EVL-01 bis EVL-07)..."
echo ""
bash eval/run_all_evl_tests.sh
EVL_RESULT=$?
echo ""

echo "=========================================="
echo "ME-24 - Zusammenfassung"
echo "=========================================="

if [ $SRC_RESULT -eq 0 ] && [ $EVL_RESULT -eq 0 ]; then
    echo "✅ ALLE ME-24 TESTS BESTANDEN!"
    exit 0
else
    echo "❌ ME-24 TESTS MIT FEHLERN"
    exit 1
fi
