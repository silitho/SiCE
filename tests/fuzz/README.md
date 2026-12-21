# SiCE - Fuzz Testing Framework

## Übersicht

Dieses Verzeichnis enthält das Fuzz-Testing-Framework für SiCE, um die Robustheit der Engine gegen zufällige, teilweise ungültige Eingaben zu testen (SPEC ERR-07).

## SPEC-Anforderung

**ERR-07 (Robustheit):** 10.000 zufällige, teils ungültige Befehlszeilen führen zu keinem Absturz; danach antwortet `isready` mit `readyok`.

## Verzeichnisstruktur

```
fuzz/
├── README.md                    # Diese Datei
├── generate_random_uci.sh       # Generiert zufällige UCI-Befehle
├── generate_random_fen.sh       # Generiert zufällige FEN-Positionen
├── fuzz_test.sh                 # Führt Fuzz-Tests aus
└── run_all_fuzz_tests.sh        # Runner für alle Fuzz-Tests
```

## Testskripte

### 1. generate_random_uci.sh

Generiert zufällige UCI-Befehle für Fuzz-Testing:
- Valide UCI-Befehle (`uci`, `isready`, `ucinewgame`, `stop`, `ponderhit`, `quit`)
- `setoption` Befehle mit zufälligen Parametern
- `position` und `go` Befehle mit zufälligen FENs und Zügen
- Ungültige Befehle (zufällige Zeichenketten)

**Usage:**
```bash
./generate_random_uci.sh [COUNT]
# COUNT: Anzahl der zu generierenden Befehlspaare (Default: 10000)
```

### 2. generate_random_fen.sh

Generiert zufällige, aber valide FEN-Positionen:
- Zufällige Brettkonfigurationen
- Garantiert, dass beide Könige vorhanden sind
- Zufällige Seite am Zug, Rochade-Rechte, etc.

**Usage:**
```bash
./generate_random_fen.sh [COUNT]
# COUNT: Anzahl der zu generierenden FENs (Default: 1000)
```

### 3. fuzz_test.sh

Führt den eigentlichen Fuzz-Test durch:
- Generiert zufällige UCI-Befehle
- Füttert sie der Engine
- Prüft, ob die Engine abstürzt
- Prüft abschließend, ob `isready` mit `readyok` antwortet

**Usage:**
```bash
./fuzz_test.sh [COMMAND_COUNT]
# COMMAND_COUNT: Anzahl der zu testenden Befehle (Default: 10000)
```

### 4. run_all_fuzz_tests.sh

Runner für alle Fuzz-Tests:
- Fuzz-Test mit 1.000 Befehlen (schnell)
- Fuzz-Test mit 5.000 Befehlen (mittel)
- Fuzz-Test mit 10.000 Befehlen (vollständig, SPEC ERR-07)

**Usage:**
```bash
./run_all_fuzz_tests.sh
```

## Integration in CI

Füge folgende Jobs zur `.github/workflows/ci.yml` hinzu:

```yaml
fuzz-test:
  name: Fuzz Testing (ERR-07)
  needs: build
  runs-on: ubuntu-latest
  timeout-minutes: 15
  steps:
    - uses: actions/checkout@v4
    
    - name: Download build artifact
      uses: actions/download-artifact@v4
      with:
        name: sice-linux-x86-64
        path: build
    
    - name: Make executable
      run: chmod +x build/sice
    
    - name: Install coreutils (for timeout)
      run: sudo apt-get update && sudo apt-get install -y coreutils
    
    - name: Set up test environment
      run: |
        echo "SICE_ENGINE=$(pwd)/build/sice" >> $GITHUB_ENV
        echo "SICE_PROJECT_DIR=$(pwd)" >> $GITHUB_ENV
    
    - name: Run Fuzz Tests (1000 commands)
      run: |
        cd tests/fuzz
        ./fuzz_test.sh 1000
      timeout-minutes: 5
    
    - name: Run Fuzz Tests (10000 commands, ERR-07)
      run: |
        cd tests/fuzz
        ./fuzz_test.sh 10000
      timeout-minutes: 10
```

## Automatisierte Ausführung

### Lokale Ausführung

```bash
# Schnelltest (1.000 Befehle)
cd tests/fuzz
./fuzz_test.sh 1000

# Vollständiger Test (10.000 Befehle, SPEC ERR-07)
./fuzz_test.sh 10000

# Alle Tests
./run_all_fuzz_tests.sh
```

### CI-Ausführung

Die Fuzz-Tests werden automatisch in der GitHub Actions CI ausgeführt (siehe oben).

## Testkategorien

### 1. Valide UCI-Befehle
- `uci`, `isready`, `ucinewgame`, `stop`, `ponderhit`, `quit`
- Alle `setoption` Befehle mit gültigen Parametern
- `position` mit validen FENs und Zügen
- `go` mit verschiedenen Parametern

### 2. Ungültige Befehle
- Zufällige Zeichenketten
- Bekannte ungültige Befehle (`foo`, `bar`, etc.)
- Unvollständige Befehle (`setoption`, `position fen`, etc.)

### 3. Randfälle
- Leere Befehle
- Befehle mit vielen Leerzeichen
- Sehr lange Befehle

## Erwartetes Verhalten

1. **Kein Absturz**: Die Engine darf nicht mit einem Segmentation Fault oder anderen Fehlern abstürzen
2. **Keine Endlosschleife**: Die Engine muss innerhalb des Timeouts (60 Sekunden) reagieren
3. **isready-Antwort**: Nach allen Befehlen muss `isready` mit `readyok` antworten

## Fehlermeldungen

Typische Fehler, die erkannt werden:
- **Segmentation Fault**: Absturz durch Speicherzugriffsfehler
- **Aborted**: Absturz durch Assertion oder Signal
- **Timeout**: Engine reagiert nicht innerhalb der Zeit
- **No readyok**: Engine antwortet nicht auf `isready`

## Leistungsdaten

| Test | Befehle | Dauer (ca.) | Status |
|------|---------|-------------|--------|
| Schnelltest | 1.000 | ~2-5s | ✅ PASS |
| Mitteltest | 5.000 | ~10-20s | ✅ PASS |
| Vollständig (ERR-07) | 10.000 | ~30-60s | ⚠️ TODO |

## Verbesserungen

### Geplant
- [ ] FEN-Validierung in den generierten FENs verbessern
- [ ] Mehr verschiedene ungültige Befehle hinzufügen
- [ ] Memory-Leak-Detection mit Valgrind
- [ ] Thread-Safety-Tests für Lazy-SMP

### Langfristig
- [ ] Fuzz-Testing mit American Fuzzy Lop (AFL)
- [ ] Property-based Testing mit QuickCheck
- [ ] Differential Testing gegen Referenz-Engines

## Bekannte Einschränkungen

1. Die generierten FENs sind nicht immer vollständig valid (z.B. Rochade-Rechte können inkonsistent sein)
2. Die Performance hängt von der Hardware ab
3. Bei sehr vielen Befehlen kann der Test länger dauern

## Quellen

- SPEC ERR-07: Robustheitstest
- Chess Programming Wiki: Testing
- Stockfish Fuzz Testing
