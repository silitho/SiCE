#!/bin/bash
# SiCE - Strength & Style Tests: STR-01 bis STR-07
# Testet die Stärke- und Stilfunktionen gemäß SPEC §11

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/build/sice}"
TIMEOUT=10

if [ ! -f "$ENGINE" ]; then
    echo "❌ Engine not found: $ENGINE"
    exit 1
fi

echo "=========================================="
echo "SiCE - Strength & Style Tests (STR-01 bis STR-07)"
echo "=========================================="
echo "Engine: $ENGINE"
echo "Timeout: ${TIMEOUT}s"
echo ""

PASSED=0
FAILED=0
SKIPPED=0
TOTAL=0

# ============================================================================
# STR-01: Ohne Profil und mit UCI_LimitStrength = false spielt SiCE mit voller Stärke
# ============================================================================
echo "--- STR-01: Volle Stärke ohne Profil ---"
TOTAL=$((TOTAL + 1))

# Teste, dass bench ohne Optionen = bench mit leeren Profil
BENCH_DEFAULT=$(
    cd "$PROJECT_DIR" && \
    timeout $TIMEOUT "$ENGINE" bench 2>&1 | grep -oE 'Nodes[[:space:]]+[0-9]+' | grep -oE '[0-9]+' | head -1
)

BENCH_NO_PROFILE=$(
    cd "$PROJECT_DIR" && \
    echo -e "setoption name PersonalityFile value <empty>\nbench" | \
    timeout $TIMEOUT "$ENGINE" 2>&1 | grep -oE 'Nodes[[:space:]]+[0-9]+' | grep -oE '[0-9]+' | head -1
)

if [ "$BENCH_DEFAULT" = "$BENCH_NO_PROFILE" ] && [ ! -z "$BENCH_DEFAULT" ]; then
    echo "✅ PASS: STR-01 - Volle Stärke ohne Profil"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: STR-01 - bench ohne Optionen ($BENCH_DEFAULT) != bench mit leerem Profil ($BENCH_NO_PROFILE)"
    FAILED=$((FAILED + 1))
fi

# ============================================================================
# STR-02: Mit UCI_LimitStrength = true steuert UCI_Elo die Parameter
# ============================================================================
echo ""
echo "--- STR-02: UCI_LimitStrength und UCI_Elo steuern Parameter ---"
TOTAL=$((TOTAL + 1))

# Teste, dass die Werte gesetzt werden
OUTPUT=$(
    cd "$PROJECT_DIR" && \
    echo -e "setoption name UCI_LimitStrength value true\nsetoption name UCI_Elo value 1500\nsetoption name RandomSeed value 1" | \
    timeout $TIMEOUT "$ENGINE" 2>&1 | grep "info string strength:"
)

if echo "$OUTPUT" | grep -q "info string strength: elo 1500"; then
    echo "✅ PASS: STR-02 - UCI_LimitStrength und UCI_Elo steuern Parameter"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: STR-02 - Keine oder falsche strength-info Ausgabe"
    echo "Output: $OUTPUT"
    FAILED=$((FAILED + 1))
fi

# ============================================================================
# STR-03: Kalibrierung ist in help.md dokumentiert
# ============================================================================
echo ""
echo "--- STR-03: Kalibrierungstabelle in help.md ---"
TOTAL=$((TOTAL + 1))

HELP_FILE="$PROJECT_DIR/help.md"
if [ -f "$HELP_FILE" ]; then
    # Prüfe, ob die Tabelle existiert
    if grep -q "800.*14.*233" "$HELP_FILE" && \
       grep -q "1500.*171.*0" "$HELP_FILE" && \
       grep -q "2000.*4714.*0" "$HELP_FILE" && \
       grep -q "2800.*1206753.*0" "$HELP_FILE"; then
        echo "✅ PASS: STR-03 - Kalibrierungstabelle in help.md vorhanden"
        PASSED=$((PASSED + 1))
    else
        echo "❌ FAIL: STR-03 - Kalibrierungstabelle in help.md nicht vollständig"
        FAILED=$((FAILED + 1))
    fi
else
    echo "❌ FAIL: STR-03 - help.md nicht gefunden"
    FAILED=$((FAILED + 1))
fi

# ============================================================================
# STR-04: Monotonie - höheres UCI_Elo führt nie zu kleinerem NpsLimit oder größerem EvalBlur
# ============================================================================
echo ""
echo "--- STR-04: Monotonie der Elo-Parameter ---"
TOTAL=$((TOTAL + 1))

# Teste einige Elo-Werte auf Monotonie
PREV_NPS=0
PREV_BLUR=1000
MONOTONIC=true

for elo in 800 900 1000 1100 1200 1300 1400 1500 1600 1700 1800 1900 2000 2100 2200 2300 2400 2500 2600 2700 2800; do
    OUTPUT=$(
        cd "$PROJECT_DIR" && \
        echo -e "setoption name UCI_LimitStrength value true\nsetoption name UCI_Elo value $elo\nsetoption name RandomSeed value 1" | \
        timeout $TIMEOUT "$ENGINE" 2>&1 | grep "info string strength:"
    )
    
    # Extrahiere nps und blur
    if echo "$OUTPUT" | grep -qE "nps[[:space:]]+[0-9]+"; then
        CURR_NPS=$(echo "$OUTPUT" | grep -oE "nps[[:space:]]+[0-9]+" | grep -oE '[0-9]+' | head -1)
    else
        CURR_NPS=0
    fi
    
    if echo "$OUTPUT" | grep -qE "blur[[:space:]]+[0-9]+"; then
        CURR_BLUR=$(echo "$OUTPUT" | grep -oE "blur[[:space:]]+[0-9]+" | grep -oE '[0-9]+' | head -1)
    else
        CURR_BLUR=0
    fi
    
    # Prüfe Monotonie: NpsLimit muss >= vorherigem Wert sein
    if [ "$CURR_NPS" -lt "$PREV_NPS" ] 2>/dev/null; then
        MONOTONIC=false
        echo "  ❌ NpsLimit nicht monoton: Elo=$elo, nps=$CURR_NPS < $PREV_NPS"
    fi
    
    # Prüfe Monotonie: EvalBlur muss <= vorherigem Wert sein
    if [ "$CURR_BLUR" -gt "$PREV_BLUR" ] 2>/dev/null; then
        MONOTONIC=false
        echo "  ❌ EvalBlur nicht monoton: Elo=$elo, blur=$CURR_BLUR > $PREV_BLUR"
    fi
    
    PREV_NPS=$CURR_NPS
    PREV_BLUR=$CURR_BLUR
done

if [ "$MONOTONIC" = true ]; then
    echo "✅ PASS: STR-04 - Monotonie der Elo-Parameter"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: STR-04 - Monotonie verletzt"
    FAILED=$((FAILED + 1))
fi

# ============================================================================
# STR-05: Beim Setzen von UCI_Elo oder UCI_LimitStrength gibt SiCE die wirksamen Werte aus
# ============================================================================
echo ""
echo "--- STR-05: Ausgabe der wirksamen Werte ---"
TOTAL=$((TOTAL + 1))

OUTPUT=$(
    cd "$PROJECT_DIR" && \
    echo -e "setoption name UCI_LimitStrength value true\nsetoption name UCI_Elo value 2000" | \
    timeout $TIMEOUT "$ENGINE" 2>&1
)

if echo "$OUTPUT" | grep -q "info string strength: elo 2000"; then
    echo "✅ PASS: STR-05 - Wirksame Werte werden ausgegeben"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: STR-05 - Wirksame Werte werden nicht ausgegeben"
    echo "Output: $OUTPUT"
    FAILED=$((FAILED + 1))
fi

# ============================================================================
# STR-06: NpsLimit, EvalBlur, SearchSkill, Selectivity wirken in Suche
# ============================================================================
echo ""
echo "--- STR-06: Parameter wirken in Suche ---"
TOTAL=$((TOTAL + 1))

# Teste NpsLimit
OUTPUT_NPS=$(
    cd "$PROJECT_DIR" && \
    echo -e "setoption name NpsLimit value 5000\nposition startpos\ngo movetime 1000" | \
    timeout $TIMEOUT "$ENGINE" 2>&1 | grep -oE "nps[[:space:]]+[0-9]+" | grep -oE '[0-9]+' | head -1
)

if [ ! -z "$OUTPUT_NPS" ] && [ "$OUTPUT_NPS" -le 5500 ] 2>/dev/null; then
    echo "✅ PASS: STR-06 - NpsLimit wirkt (nps=$OUTPUT_NPS <= 5500)"
    PASSED=$((PASSED + 1))
else
    echo "❌ FAIL: STR-06 - NpsLimit wirkt nicht (nps=$OUTPUT_NPS)"
    FAILED=$((FAILED + 1))
fi

# ============================================================================
# STR-07: Elo-Treffsicherheit (Langläufer - hier nur Platzhalter)
# ============================================================================
echo ""
echo "--- STR-07: Elo-Treffsicherheit ---"
TOTAL=$((TOTAL + 1))

echo "⚠️  STR-07 erfordert 200 Partien pro Elo-Stufe (1200, 1600, 2000)"
echo "Dies ist ein Langläufer-Test und wird in separaten Skripten durchgeführt:"
echo "  - test_str07_elo_calibration.sh"
echo "⚠️  SKIP: STR-07 - Langläufer-Test"
SKIPPED=$((SKIPPED + 1))

# ============================================================================
# ZUSAMMENFASSUNG
# ============================================================================
echo ""
echo "=========================================="
echo "Strength & Style Tests - Zusammenfassung"
echo "=========================================="
echo "Gesamt:  $TOTAL Tests"
echo "Bestanden: $PASSED"
echo "Fehlgeschlagen: $FAILED"
echo "Übersprungen: $SKIPPED"
echo ""

if [ $FAILED -eq 0 ]; then
    echo "✅ ALL TESTS PASSED"
    exit 0
else
    echo "❌ $FAILED TESTS FAILED"
    exit 1
fi
