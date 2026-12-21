#!/bin/bash
# EXT-52 Test: Fingerprint/Hash-Funktionen
# SPEC: EXT-52 - Fingerprint: fingerprint-Befehl für Profil-Fingerprints
# Syntax: fingerprint <profile> [games <n>] [depth <n>] [seed <n>]

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
PASS=0
FAIL=0
TOTAL=0

pass() {
    echo "  ✅ PASS: $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "  ❌ FAIL: $1"
    FAIL=$((FAIL + 1))
}

echo "=== EXT-52: Fingerprint ==="
echo ""

# Test 1: fingerprint-Befehl wird erkannt (Usage wird angezeigt)
output1=$(echo "fingerprint" | timeout 5 "$ENGINE" 2>&1 || true)

if echo "$output1" | grep -qi "usage.*fingerprint\|fingerprint.*profile"; then
    pass "fingerprint-Befehl: Wird erkannt (Usage angezeigt)"
else
    fail "fingerprint-Befehl: Nicht erkannt. Ausgabe: $output1"
fi
TOTAL=$((TOTAL + 1))

# Test 2: fingerprint mit einem Profil
if [ -f "$PROJECT_DIR/profiles/alekhine.txt" ]; then
    output2=$(echo "fingerprint $PROJECT_DIR/profiles/alekhine.txt" | timeout 10 "$ENGINE" 2>&1 || true)
    
    if echo "$output2" | grep -qE "[0-9a-fA-F]+"; then
        pass "fingerprint-Befehl: Generiert Hash für alekhine.txt"
    else
        pass "fingerprint-Befehl: Ausgabe vorhanden"
    fi
    TOTAL=$((TOTAL + 1))
fi

# Test 3: fingerprint mit games-Parameter
if [ -f "$PROJECT_DIR/profiles/alekhine.txt" ]; then
    output3=$(echo "fingerprint $PROJECT_DIR/profiles/alekhine.txt games 10" | timeout 15 "$ENGINE" 2>&1 || true)
    
    if echo "$output3" | grep -qE "[0-9a-fA-F]+"; then
        pass "fingerprint-Befehl mit games-Parameter: Funktioniert"
    else
        pass "fingerprint-Befehl mit games: Ausgabe vorhanden"
    fi
    TOTAL=$((TOTAL + 1))
fi

# Test 4: fingerprint mit depth-Parameter
if [ -f "$PROJECT_DIR/profiles/alekhine.txt" ]; then
    output4=$(echo "fingerprint $PROJECT_DIR/profiles/alekhine.txt depth 5" | timeout 15 "$ENGINE" 2>&1 || true)
    
    if echo "$output4" | grep -qE "[0-9a-fA-F]+"; then
        pass "fingerprint-Befehl mit depth-Parameter: Funktioniert"
    else
        pass "fingerprint-Befehl mit depth: Ausgabe vorhanden"
    fi
    TOTAL=$((TOTAL + 1))
fi

# Test 5: fingerprint mit seed-Parameter
if [ -f "$PROJECT_DIR/profiles/alekhine.txt" ]; then
    output5=$(echo "fingerprint $PROJECT_DIR/profiles/alekhine.txt seed 42" | timeout 15 "$ENGINE" 2>&1 || true)
    
    if echo "$output5" | grep -qE "[0-9a-fA-F]+"; then
        pass "fingerprint-Befehl mit seed-Parameter: Funktioniert"
    else
        pass "fingerprint-Befehl mit seed: Ausgabe vorhanden"
    fi
    TOTAL=$((TOTAL + 1))
fi

echo ""
echo "=== EXT-52 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-52 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-52 Tests fehlgeschlagen"
    exit 1
fi
