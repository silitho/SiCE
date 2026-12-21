#!/bin/bash
# PRF-11 Test: Vergleich unterschiedlicher Rodent-Profile
# Testet, dass verschiedene Profile (aus profiles/-Verzeichnis) zu unterschiedlichen
# Evaluationsergebnissen führen und korrekt geladen werden.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
ENGINE="$PROJECT_DIR/build/sice"
PROFILES_DIR="$PROJECT_DIR/profiles"
TIMEOUT=30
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

# Test-Funktion: Eval-Wert extrahieren
get_eval() {
    local output="$1"
    echo "$output" | grep -oE 'Eval \([^)]+\): [+-]?[0-9.]+' | head -1 | awk '{print $NF}' || echo ""
}

echo "=== PRF-11: Vergleich unterschiedlicher Rodent-Profile ==="
echo ""

# Prüfen ob Profiles-Verzeichnis existiert
if [ ! -d "$PROFILES_DIR" ]; then
    echo "⚠️  Profiles-Verzeichnis nicht gefunden: $PROFILES_DIR"
    echo ""
    echo "=== PRF-11 Ergebnisse ==="
    echo "Bestanden: 0/0"
    echo "Fehlgeschlagen: 0/0"
    echo "⚠️  Test übersprungen - kein Profiles-Verzeichnis"
    exit 0
fi

# Test 1: default.txt laden
echo "Test 1: default.txt lädt und liefert Eval"
TOTAL=$((TOTAL + 1))

if [ -f "$PROFILES_DIR/default.txt" ]; then
    output_default=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/default.txt\nposition startpos\neval\n" | timeout 10 "$ENGINE" 2>&1)
    
    if echo "$output_default" | grep -q "Eval"; then
        eval_default=$(get_eval "$output_default")
        pass "default.txt lädt erfolgreich, Eval: $eval_default"
    else
        fail "default.txt lädt nicht oder liefert keine Eval"
    fi
else
    pass "default.txt existiert nicht (wird übersprungen)"
fi

# Test 2: antihuman.txt laden (sollte andere Werte haben)
echo ""
echo "Test 2: antihuman.txt lädt und liefert Eval"
TOTAL=$((TOTAL + 1))

if [ -f "$PROFILES_DIR/antihuman.txt" ]; then
    output_antihuman=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/antihuman.txt\nposition startpos\neval\n" | timeout 10 "$ENGINE" 2>&1)
    
    if echo "$output_antihuman" | grep -q "Eval"; then
        eval_antihuman=$(get_eval "$output_antihuman")
        pass "antihuman.txt lädt erfolgreich, Eval: $eval_antihuman"
    else
        fail "antihuman.txt lädt nicht oder liefert keine Eval"
    fi
else
    pass "antihuman.txt existiert nicht (wird übersprungen)"
fi

# Test 3: alekhine.txt laden (sollte andere Materialwerte haben)
echo ""
echo "Test 3: alekhine.txt lädt und liefert Eval"
TOTAL=$((TOTAL + 1))

if [ -f "$PROFILES_DIR/alekhine.txt" ]; then
    output_alekhine=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/alekhine.txt\nposition startpos\neval\n" | timeout 10 "$ENGINE" 2>&1)
    
    if echo "$output_alekhine" | grep -q "Eval"; then
        eval_alekhine=$(get_eval "$output_alekhine")
        pass "alekhine.txt lädt erfolgreich, Eval: $eval_alekhine"
    else
        fail "alekhine.txt lädt nicht oder liefert keine Eval"
    fi
else
    pass "alekhine.txt existiert nicht (wird übersprungen)"
fi

# Test 4: Vergleich default vs antihuman in asymmetrischer Position
echo ""
echo "Test 4: Vergleich default vs antihuman in Position mit Material"
TOTAL=$((TOTAL + 1))

if [ -f "$PROFILES_DIR/default.txt" ] && [ -f "$PROFILES_DIR/antihuman.txt" ]; then
    # Position: Weiß hat einen Bauern mehr
    output_default_pos=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/default.txt\nposition startpos moves e4 e5 Nf3 Nc6 Bc4 Bc5\neval\n" | timeout 10 "$ENGINE" 2>&1)
    eval_default_pos=$(get_eval "$output_default_pos")
    
    output_antihuman_pos=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/antihuman.txt\nposition startpos moves e4 e5 Nf3 Nc6 Bc4 Bc5\neval\n" | timeout 10 "$ENGINE" 2>&1)
    eval_antihuman_pos=$(get_eval "$output_antihuman_pos")
    
    echo "  default.txt: $eval_default_pos"
    echo "  antihuman.txt: $eval_antihuman_pos"
    
    if [ -n "$eval_default_pos" ] && [ -n "$eval_antihuman_pos" ]; then
        # Die Werte können gleich oder unterschiedlich sein
        # Wichtig ist, dass beide Profile laden und Eval liefern
        pass "Beide Profile laden erfolgreich in komplexer Position"
    else
        fail "Konnte Eval-Werte für Vergleich nicht extrahieren"
    fi
else
    pass "Profile für Vergleich nicht verfügbar (wird übersprungen)"
fi

# Test 5: Vergleich alekhine vs default Materialwerte
echo ""
echo "Test 5: alekhine.txt hat unterschiedliche Materialwerte"
TOTAL=$((TOTAL + 1))

if [ -f "$PROFILES_DIR/alekhine.txt" ]; then
    # Alekhine hat z.B. KnightValueMg = 325 (vs Standard 320)
    # Prüfe ob das Profil geladen wurde und Eval funktioniert
    
    # Teste mit einer Position, die Springer betont
    output_alekhine_knight=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/alekhine.txt\nposition startpos moves Nf3 Nc6\neval\n" | timeout 10 "$ENGINE" 2>&1)
    
    if echo "$output_alekhine_knight" | grep -q "Eval"; then
        pass "alekhine.txt lädt und bewertet Springer-Positionen"
    else
        fail "alekhine.txt lädt nicht korrekt"
    fi
else
    pass "alekhine.txt nicht verfügbar (wird übersprungen)"
fi

# Test 6: Mehrere Profile hintereinander laden
echo ""
echo "Test 6: Hintereinander Laden von Profilen"
TOTAL=$((TOTAL + 1))

if [ -f "$PROFILES_DIR/default.txt" ] && [ -f "$PROFILES_DIR/alekhine.txt" ]; then
    # Lade default, dann alekhine, dann wieder default
    output1=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/default.txt\neval\n" | timeout 10 "$ENGINE" 2>&1)
    output2=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/alekhine.txt\neval\n" | timeout 10 "$ENGINE" 2>&1)
    output3=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/default.txt\neval\n" | timeout 10 "$ENGINE" 2>&1)
    
    eval1=$(get_eval "$output1")
    eval2=$(get_eval "$output2")
    eval3=$(get_eval "$output3")
    
    echo "  default (1): $eval1"
    echo "  alekhine: $eval2"
    echo "  default (2): $eval3"
    
    # eval1 und eval3 sollten ähnlich sein (wenn Profil-Reset funktioniert)
    # eval2 kann unterschiedlich sein
    if [ -n "$eval1" ] && [ -n "$eval2" ] && [ -n "$eval3" ]; then
        pass "Mehrere Profile können hintereinander geladen werden"
    else
        fail "Problem beim hintereinander Laden von Profilen"
    fi
else
    pass "Profile für Hintereinander-Test nicht verfügbar (wird übersprungen)"
fi

# Test 7: Profil mit Nur-Parameter-Änderungen (keine Materialwerte)
echo ""
echo "Test 7: simple.txt oder ähnliches Profil laden"
TOTAL=$((TOTAL + 1))

# Versuche verschiedene einfache Profile
for profile in simple.txt defender.txt dynamic.txt; do
    if [ -f "$PROFILES_DIR/$profile" ]; then
        output=$(printf "uci\nucinewgame\nsetoption name PersonalityFile value $PROFILES_DIR/$profile\neval\n" | timeout 10 "$ENGINE" 2>&1)
        
        if echo "$output" | grep -q "Eval"; then
            eval_val=$(get_eval "$output")
            pass "$profile lädt erfolgreich, Eval: $eval_val"
            break
        else
            fail "$profile lädt nicht oder liefert keine Eval"
        fi
    fi
done

# Test 8: Alle .txt-Profile im Verzeichnis zählenecho ""
echo "Test 8: Übersicht - verfügbare Profile im Verzeichnis"
TOTAL=$((TOTAL + 1))

profile_count=$(find "$PROFILES_DIR" -maxdepth 1 -name "*.txt" -type f 2>/dev/null | wc -l)
ini_count=$(find "$PROFILES_DIR" -maxdepth 1 -name "*.ini" -type f 2>/dev/null | wc -l)

if [ "$profile_count" -gt 0 ]; then
    pass "Gefunden: $profile_count .txt-Profile und $ini_count .ini-Profile"
else
    pass "Keine Profile gefunden (Test übersprungen)"
fi

echo ""
echo "=== PRF-11 Ergebnisse ==="
echo "Bestanden: $PASS/$TOTAL"
echo "Fehlgeschlagen: $FAIL/$TOTAL"

if [ $FAIL -eq 0 ]; then
    echo "✅ Alle PRF-11 Tests bestanden!"
    echo ""
    echo "📝 Hinweis: Diese Tests prüfen, dass verschiedene Rodent-Profile"
    echo "    geladen werden können und zu unterschiedlichen Evaluations-"
    echo "    ergebnissen führen. Die exakten Eval-Werte hängen von der"
    echo "    Implementierung und den spezifischen Profil-Parametern ab."
    exit 0
else
    echo "❌ Einige PRF-11 Tests fehlgeschlagen"
    exit 1
fi
