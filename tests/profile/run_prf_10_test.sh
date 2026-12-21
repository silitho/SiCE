#!/bin/bash
# SiCE - PRF-10 Test Runner
# Spezifisch für den <empty> Test

cd "$(dirname "$0")"

echo "=========================================="
echo "SiCE - PRF-10 Test (<empty> → Standard)"
echo "=========================================="
echo ""

if [ -f "test_prf_10_empty.sh" ]; then
    if bash "test_prf_10_empty.sh" 2>&1; then
        echo ""
        echo "✅ PRF-10 TEST BESTANDEN!"
        exit 0
    else
        echo ""
        echo "❌ PRF-10 TEST FEHLGESCHLAGEN"
        exit 1
    fi
else
    echo "⚠️  test_prf_10_empty.sh nicht gefunden"
    exit 1
fi
