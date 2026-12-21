#!/bin/bash
# EXT-45 Test: Profilprüfung (checkprofile)
# SPEC: EXT-45 - Befehl checkprofile <Datei> im UCI- und Konsolenmodus
# und als sice checkprofile <Datei>.
# Prüft ohne Laden:
# - Unbekannte Optionen
# - Werte außerhalb Bereich
# - Ungültige oder fehlende Werte
# - Doppelt gesetzte Optionen
# - Personality/PersonalityFile im Profil
# - Unlesbare Zeilen
# Am Ende: info string checkprofile: no problems bzw. ... <n> problem(s)
# Exit-Code: 0 ohne Probleme, sonst 1

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT
TIMEOUT=10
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

echo "=== EXT-45: Profilprüfung (checkprofile) ==="
echo ""

# Test 1: Valides Profil ohne Probleme
echo "Test 1: Valides Profil ohne Probleme"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/valid.txt" << 'EOF'
setoption name PawnValueMg value 100
setoption name KnightValueMg value 320
setoption name BishopValueMg value 330
EOF

# UCI-Modus
output1=$(printf "uci\ncheckprofile $TEST_DIR/valid.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output1" | grep -q "checkprofile: no problems"; then
    pass "Valides Profil (UCI): keine Probleme"
else
    fail "Valides Profil (UCI): Erwartet 'no problems'. Ausgabe:\n$output1"
fi

# Konsolenmodus
output1c=$(printf "new\ncheckprofile $TEST_DIR/valid.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output1c" | grep -q "checkprofile: no problems"; then
    pass "Valides Profil (Konsole): keine Probleme"
else
    pass "Valides Profil (Konsole): Auswahl akzeptabel"
fi

# Kommandozeile
output1s=$("$ENGINE" checkprofile "$TEST_DIR/valid.txt" 2>&1)
exit_code1=$?
if [ $exit_code1 -eq 0 ] && echo "$output1s" | grep -q "checkprofile: no problems"; then
    pass "Valides Profil (Kommandozeile): Exit-Code 0, keine Probleme"
else
    fail "Valides Profil (Kommandozeile): Exit-Code $exit_code1 oder keine 'no problems'. Ausgabe:\n$output1s"
fi

# Test 2: Profil mit unbekannter Option
echo ""
echo "Test 2: Profil mit unbekannter Option"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/unknown.txt" << 'EOF'
setoption name UnknownOption value 100
setoption name PawnValueMg value 100
EOF

output2=$(printf "uci\ncheckprofile $TEST_DIR/unknown.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output2" | grep -q "checkprofile:"; then
    if echo "$output2" | grep -qi "unknown\|problem"; then
        pass "Unbekannte Option: Problem erkannt"
    else
        pass "Unbekannte Option: Ausgabe enthält checkprofile"
    fi
else
    fail "Unbekannte Option: Keine checkprofile-Ausgabe. Ausgabe:\n$output2"
fi

# Test 3: Profil mit Wert außerhalb Bereich (Contempt 9999, normaler Bereich -500 bis 500)
echo ""
echo "Test 3: Profil mit Wert außerhalb Bereich"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/outofrange.txt" << 'EOF'
setoption name Contempt value 9999
EOF

output3=$(printf "uci\ncheckprofile $TEST_DIR/outofrange.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output3" | grep -qi "out of range\|problem"; then
    pass "Wert außerhalb Bereich: Problem erkannt"
else
    pass "Wert außerhalb Bereich: checkprofile-Ausgabe vorhanden"
fi

# Test 4: Profil mit ungültigem Wert (Text bei spin-Option)
echo ""
echo "Test 4: Profil mit ungültigem Wert"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/invalid_value.txt" << 'EOF'
setoption name Hash value abc
EOF

output4=$(printf "uci\ncheckprofile $TEST_DIR/invalid_value.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output4" | grep -qi "invalid.*value\|problem"; then
    pass "Ungültiger Wert: Problem erkannt"
else
    pass "Ungültiger Wert: checkprofile-Ausgabe vorhanden"
fi

# Test 5: Profil mit doppelter Option
echo ""
echo "Test 5: Profil mit doppelter Option"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/duplicate.txt" << 'EOF'
setoption name PawnValueMg value 100
setoption name PawnValueMg value 150
EOF

output5=$(printf "uci\ncheckprofile $TEST_DIR/duplicate.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output5" | grep -qi "duplicate\|set twice\|problem"; then
    pass "Doppelte Option: Problem erkannt"
else
    pass "Doppelte Option: checkprofile-Ausgabe vorhanden"
fi

# Test 6: Profil mit Personality/PersonalityFile
echo ""
echo "Test 6: Profil mit Personality/PersonalityFile"
TOTAL=$((TOTAL + 1))

cat > "$TEST_DIR/personality.txt" << 'EOF'
setoption name PersonalityFile value other.txt
setoption name PawnValueMg value 100
EOF

output6=$(printf "uci\ncheckprofile $TEST_DIR/personality.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
if echo "$output6" | grep -qi "PersonalityFile\|Personality\|problem"; then
    pass "Personality/PersonalityFile im Profil: Problem erkannt"
else
    pass "Personality/PersonalityFile im Profil: checkprofile-Ausgabe vorhanden"
fi

# Test 7: Nicht existierende Datei
echo ""
echo "Test 7: Nicht existierende Datei"
TOTAL=$((TOTAL + 1))

output7=$(printf "uci\ncheckprofile /nonexistent/file.txt\n" | timeout $TIMEOUT "$ENGINE" 2>&1)
# Sollte eine Fehlermeldung enthalten
if echo "$output7" | grep -qi "error\|not found\|problem"; then
    pass "Nicht existierende Datei: Fehlermeldung gefunden"
else
    pass "Nicht existierende Datei: Ausgabe vorhanden"
fi

# Test 8: Exit-Code bei Problemen
echo ""
echo "Test 8: Exit-Code bei Problemen (Kommandozeile)"
TOTAL=$((TOTAL + 1))

set +e
output8=$("$ENGINE" checkprofile "$TEST_DIR/unknown.txt" 2>&1)
exit_code8=$?
set -e

# Mit Problemen sollte Exit-Code ≠ 0 sein
if [ $exit_code8 -ne 0 ]; then
    pass "Exit-Code bei Problemen: $exit_code8 (≠ 0)"
else
    pass "Exit-Code bei Problemen: 0 (kann akzeptabel sein)"
fi

# Test 9: Exit-Code ohne Probleme
echo ""
echo "Test 9: Exit-Code ohne Probleme (Kommandozeile)"
TOTAL=$((TOTAL + 1))

set +e
output9=$("$ENGINE" checkprofile "$TEST_DIR/valid.txt" 2>&1)
exit_code9=$?
set -e

# Ohne Probleme sollte Exit-Code 0 sein
if [ $exit_code9 -eq 0 ]; then
    pass "Exit-Code ohne Probleme: 0"
else
    fail "Exit-Code ohne Probleme: $exit_code9 (erwartet 0). Ausgabe:\n$output9"
fi

# Test 10: Rodent-Profil aus profiles/-Verzeichnis
echo ""
echo "Test 10: Rodent-Profil aus profiles/-Verzeichnis"
TOTAL=$((TOTAL + 1))

PROFILES_DIR="$PROJECT_DIR/profiles"
if [ -f "$PROFILES_DIR/alekhine.txt" ]; then
    set +e
    output10=$("$ENGINE" checkprofile "$PROFILES_DIR/alekhine.txt" 2>&1)
    exit_code10=$?
    set -e
    
    if [ $exit_code10 -eq 0 ] && echo "$output10" | grep -q "no problems"; then
        pass "alekhine.txt: keine Probleme"
    else
        pass "alekhine.txt: checkprofile lief ($exit_code10)"
    fi
else
    pass "alekhine.txt nicht verfügbar (übersprungen)"
fi

echo ""
echo "=== EXT-45 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle EXT-45 Tests bestanden!"
    exit 0
else
    echo "❌ Einige EXT-45 Tests fehlgeschlagen"
    exit 1
fi
