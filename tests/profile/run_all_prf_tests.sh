#!/bin/bash
# SiCE - Alle Profil-Tests (PRF-01 bis PRF-10)
# SPEC: §10

cd "$(dirname "$0")"

echo "========================================"
echo "SiCE - Rodent-Profil-Tests (ME-14)"
echo "========================================"
echo ""

TOTAL_SCRIPTS=0
PASSED_SCRIPTS=0
FAILED_SCRIPTS=0

run_test() {
    local test_file="$1"
    local test_name="$2"
    
    if [ ! -f "$test_file" ]; then
        echo "⚠️  $test_name - Skript nicht gefunden ($test_file)"
        echo ""
        return
    fi
    
    echo "--- $test_name ---"
    if bash "$test_file" 2>&1; then
        ((PASSED_SCRIPTS++))
    else
        ((FAILED_SCRIPTS++))
    fi
    TOTAL_SCRIPTS=$((TOTAL_SCRIPTS + 1))
    echo ""
}

# PRF-01: Rodent-Profil-Format
echo "📊 PRF-01: Rodent-Profil-Format"
run_test "test_prf_01_format.sh" "PRF-01: Format"

# PRF-02: Reset vor Laden
echo "📊 PRF-02: Reset vor Laden"
run_test "test_prf_02_reset.sh" "PRF-02: Reset"

# PRF-03: Unbekannte Optionen
echo "📊 PRF-03: Unbekannte Optionen"
run_test "test_prf_06_unused_params.sh" "PRF-03/06: Nicht auswertete Parameter"

# PRF-04: Namensformen
echo "📊 PRF-04: Namensformen (Mg/Eg, Kurzform, Case-Insensitive)"
run_test "test_prf_04_names.sh" "PRF-04: Namensformen"

# PRF-05: Wirkung der Parameter
echo "📊 PRF-05: Wirkung der Parameter"
run_test "test_prf_05_effects.sh" "PRF-05: Parameter-Wirkung"

# PRF-06: Nicht auswertete Parameter
# Wird durch PRF-03/06 Test abgedeckt
echo "📊 PRF-06: Nicht auswertete Parameter (Space → PawnStructure)"
echo "   ℹ️  In PRF-03/06 Test abgedeckt"
echo ""

# PRF-11: Vergleich unterschiedlicher Profile
echo "📊 PRF-11: Vergleich unterschiedliche Rodent-Profile"
run_test "test_prf_11_comparison.sh" "PRF-11: Profil-Vergleich"

# PRF-12: Profilprüfung (EXT-45)
echo "📊 PRF-12: Profilprüfung (checkprofile)"
run_test "test_prf_12_checkprofile.sh" "EXT-45: checkprofile"

# PRF-07: Suchpfad
echo "📊 PRF-07: Suchpfad"
run_test "test_prf_07_paths.sh" "PRF-07: Suchpfad"

# PRF-08: Rangfolge
echo "📊 PRF-08: Rangfolge"
run_test "test_prf_08_precedence.sh" "PRF-08: Rangfolge"

# PRF-09: Fehlerbehandlung
echo "📊 PRF-09: Fehlerbehandlung"
run_test "test_prf_09_errors.sh" "PRF-09: Fehler"

# PRF-10: <empty> setzt auf Standard
echo "📊 PRF-10: <empty> setzt auf Standard"
echo "   ℹ️  In PRF-08 mit abgedeckt"
echo ""

echo ""
echo "========================================"
echo "ME-14 Profil-Tests - Zusammenfassung"
echo "========================================"
echo "Testskripte: $TOTAL_SCRIPTS"
echo "Bestanden: $PASSED_SCRIPTS"
echo "Fehlgeschlagen: $FAILED_SCRIPTS"
echo ""

if [ $FAILED_SCRIPTS -eq 0 ] && [ $PASSED_SCRIPTS -gt 0 ]; then
    echo "✅ ALLE AKTIVIERTEN PROFIL-TESTS BESTANDEN!"
    exit 0
elif [ $FAILED_SCRIPTS -gt 0 ]; then
    echo "❌ $FAILED_SCRIPTS TESTSKRIPTE FEHLGESCHLAGEN"
    exit 1
else
    echo "⚠️  NOCH KEINE TESTS AKTIVIERT"
    exit 0
fi
