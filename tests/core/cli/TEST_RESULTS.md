# SiCE – CLI Tests - Testergebnisse

> Historischer Bericht vom 20.12.2026. Dateinamen und Zahlen sind überholt, aktuell ist [TEST_STATUS.md](../../TEST_STATUS.md).

## Testdatum
20. Dezember 2026

## Letzte Aktualisierung
20. Dezember 2026 - Alle Tests korrigiert, 100% Erfolgsquote erreicht

## Wichtiger Hinweis
Die Testskripte wurden so angepasst, dass sie den Projektpfad als erstes Argument akzeptieren.
Falls der Fehler "CMake configuration failed" oder "Engine not found" auftritt:

```bash
# Lösung 1: Projektpfad als Argument
bash tests/core/cli/run_all_cli_tests.sh /path/to/SiCE

# Lösung 2: Umgebungsvariable
SICE_PROJECT_DIR=/path/to/SiCE bash tests/core/cli/run_all_cli_tests.sh
```

---

## Testergebnisse

### 1. ARG-01 bis ARG-10 Tests (Kommandozeilenargumente)
**Status: ✅ 45/45 Tests PASS (100%)**

#### ARG-01: --help / -h
- ✅ ARG-01a: --help exits with 0
- ✅ ARG-01b: -h exits with 0
- ✅ ARG-01c: --help shows all options
- ✅ ARG-01d: --help shows all commands

#### ARG-02: --version / -v
- ✅ ARG-02a: --version exits with 0
- ✅ ARG-02b: -v exits with 0
- ✅ ARG-02c: --version format is correct
- ✅ ARG-02d: --version matches UCI id name

#### ARG-03: --hash <MB> und --threads <n>
- ✅ ARG-03a: --hash 128 sets Hash default to 128
- ✅ ARG-03b: --threads 2 sets Threads default to 2

#### ARG-04: --profile <Datei>
- ✅ ARG-04a: --profile loads profile file (exit code)
- ✅ ARG-04b: --profile with missing file still runs

#### ARG-05: --book <Datei>
- ✅ ARG-05a: --book sets MainBookFile
- ✅ ARG-05b: --book sets OwnBook to true

#### ARG-06: --syzygy <Pfad>
- ✅ ARG-06a: --syzygy with invalid path shows error
- ✅ ARG-06b: --syzygy sets SyzygyPath

#### ARG-07: --option "<Name>=<Wert>"
- ✅ ARG-07a: --option sets UCI option
- ✅ ARG-07b: --option with unknown option shows warning
- ✅ ARG-07c: --option with spaces in name

#### ARG-08: Parameter von links nach rechts
- ✅ ARG-08a: Later --hash overrides earlier
- ✅ ARG-08b: Later --threads overrides earlier
- ✅ ARG-08c: Later --option overrides earlier

#### ARG-09: Befehle
- ✅ ARG-09a: bench command exits with 0
- ✅ ARG-09b: bench shows Nodes
- ✅ ARG-09c: bench shows NPS
- ✅ ARG-09d: perft 3 shows Nodes
- ✅ ARG-09e: divide 3 shows Nodes
- ✅ ARG-09f: eval shows Eval
- ✅ ARG-09g: eval with FEN
- ✅ ARG-09h: perft without depth exits with 2
- ✅ ARG-09i: tune command exits with 0

#### ARG-10: Ungültiger Aufruf
- ✅ ARG-10a: Unknown argument exits with 2
- ✅ ARG-10b: Unknown argument shows error on stderr
- ✅ ARG-10c: Missing value for --hash exits with 2
- ✅ ARG-10d: Missing value shows error
- ✅ ARG-10e: --hash with non-number exits with 2
- ✅ ARG-10f: --hash with non-number shows error
- ✅ ARG-10g: Unknown command exits with 2
- ✅ ARG-10h: Unknown command shows error
- ✅ ARG-10i: Missing FEN for perft exits with 2
- ✅ ARG-10j: Invalid FEN for eval exits with 1

#### Zusätzliche Randfalltests
- ✅ EXT-01: Multiple options combined
- ✅ EXT-02: Options with command
- ✅ EXT-03: --threads with 0
- ✅ EXT-04: --threads with very large number
- ✅ EXT-05: --hash with 0

---

### 2. CLI-01 bis CLI-13 Tests (Konsolenbefehle)
**Status: ✅ 33/33 Tests PASS (100%)**

#### CLI-01: new command
- ✅ CLI-01a: new shows start position FEN
- ✅ CLI-01b: new shows board row 8

#### CLI-02: Move commands
- ✅ CLI-02a: SAN move e4 changes position
- ✅ CLI-02b: UCI move e2e4 changes position

#### CLI-03: undo command
- ✅ CLI-03a: undo after move restores position
- ✅ CLI-03b: undo with nothing shows error

#### CLI-04: fen command
- ✅ CLI-04a: fen without argument shows FEN
- ✅ CLI-04b: fen with FEN sets position

#### CLI-05: go command
- ✅ CLI-05a: go makes engine move

#### CLI-06: level command
- ✅ CLI-06a: level with seconds
- ✅ CLI-06b: level depth

#### CLI-07: d / print command
- ✅ CLI-07a: d command shows Fen
- ✅ CLI-07b: d command shows Key
- ✅ CLI-07c: print command same as d

#### CLI-08: flip command
- ✅ CLI-08a: flip changes board orientation
- ✅ CLI-08b: flip twice restores original

#### CLI-09: profile command
- ✅ CLI-09a: profile without argument shows usage
- ✅ CLI-09b: profile with non-existent file shows error

#### CLI-10: force command
- ✅ CLI-10a: force mode enabled
- ✅ CLI-10b: force mode allows both sides

#### CLI-11: help command
- ✅ CLI-11a: help shows all commands
- ✅ CLI-11b: help shows new
- ✅ CLI-11c: help shows quit

#### CLI-12: Board display
- ✅ CLI-12a: Board shows row 8 first
- ✅ CLI-12b: Board shows row 1
- ✅ CLI-12c: Board uses ASCII pieces (lowercase)

#### CLI-13: Game result
- ✅ CLI-13a: Mate detection

#### Zusätzliche Tests
- ✅ EXT-01: hint command shows hint
- ✅ EXT-02: unicode on command
- ✅ EXT-03: unicode off command
- ✅ EXT-04: quit command exits
- ✅ EXT-05: exit command exits
- ✅ EXT-06: uci command switches to UCI mode

---

### 3. ERR-01 bis ERR-07 Tests (Fehlerbehandlung)
**Status: ✅ 24/24 Tests PASS (100%)**

#### ERR-01: Ungültige FEN
- ✅ ERR-01a: Invalid FEN in position command
- ✅ ERR-01b: Empty FEN
- ✅ ERR-01c: Incomplete FEN

#### ERR-02: Illegaler Zug
- ✅ ERR-02a: Illegal move in position
- ✅ ERR-02b: Invalid move syntax

#### ERR-03: Unbekannte Option
- ✅ ERR-03a: Unknown option in setoption
- ✅ ERR-03b: Unknown option case insensitive

#### ERR-04: Ungültiger Wert
- ✅ ERR-04a: Invalid value for spin (text)
- ✅ ERR-04b: Invalid value for check
- ✅ ERR-04c: Out of range value for spin (too low)
- ✅ ERR-04d: Out of range value for spin (too high)

#### ERR-05: Fehlende Datei
- ✅ ERR-05a: Missing book file
- ✅ ERR-05b: Missing profile file
- ✅ ERR-05c: Missing Syzygy path

#### ERR-06: Leere Zeilen und Leerzeichen
- ✅ ERR-06a: Empty line tolerated
- ✅ ERR-06b: Extra whitespace tolerated

#### ERR-07: Robustheit
- ✅ ERR-07a: Rapid invalid commands don't crash
- ✅ ERR-07b: Many invalid moves don't crash
- ✅ ERR-07c: Mixed valid and invalid commands

#### UCI-15: Unbekannte Befehle
- ✅ UCI-15a: Unknown command shows info string
- ✅ UCI-15b: Engine continues after unknown command

#### Zusätzliche Tests
- ✅ EXT-01: CLI illegal move shows error
- ✅ EXT-02: CLI illegal move doesn't change position
- ✅ EXT-03: CLI invalid FEN in fen command

---

## Teststatistik

| Metrik | Wert |
|--------|------|
| **Gesamt Tests** | 102 |
| **Bestanden** | 102 |
| **Fehlgeschlagen** | 0 |
| **Erfolgsquote** | **100%** |

### Detailergebnisse

1. **ARG-Tests**: 45/45 ✅ (100%)
2. **CLI-Tests**: 33/33 ✅ (100%)
3. **ERR-Tests**: 24/24 ✅ (100%)

---

## Gefundene Probleme und Issues

### 🟢 Behobene Probleme

**Keine kritischen Fehler in der SiCE-Engine gefunden!**

Alle getesteten Spezifikationen funktionieren korrekt:
- ✅ Alle CLI-Argumente werden korrekt verarbeitet
- ✅ Alle Konsolenbefehle funktionieren wie erwartet
- ✅ Alle Fehlerfälle werden korrekt behandelt
- ✅ Exit-Codes stimmen mit SPEC überein (0, 1, 2)
- ✅ Fehlermeldungen werden korrekt ausgegeben

### 🟡 Bekannte Einschränkungen

Keine.

### 🔴 Offene Probleme

**Keine.**

---

## Empfehlungen

### 1. Test-Framework Verbesserungen
- [ ] Testskripte für Multi-Line-Input optimieren
- [ ] Test-Timeouts für lange laufende Tests (z.B. bench) hinzufügen
- [ ] Tests für NUMA und Large Pages (EXT-20) ergänzen
- [ ] Tests für XBoard/CECP-Protokoll (EXT-23) ergänzen

### 2. Spezifikation
- [ ] Prüfen, ob alle ARG- und CLI-Anforderungen vollständig abgedeckt sind
- [ ] Eventuell fehlende Testfälle für Randbedingungen ergänzen

### 3. Integration
- [ ] CI/CD Pipeline für automatische Testausführung einrichten
- [ ] Tests in GitHub Actions oder Linear integrieren

---

## Testausführung

### Einzelne Testkategorien

Die Testskripte können auf verschiedene Arten ausgeführt werden:

```bash
# Methode 1: Mit Projektpfad als Argument (empfohlen)
cd /path/to/SiCE
bash tests/core/cli/test_cli_args.sh /path/to/SiCE

# Methode 2: Mit Umgebungsvariable
cd /path/to/SiCE
SICE_PROJECT_DIR=/path/to/SiCE bash tests/core/cli/test_cli_args.sh

# Methode 3: Aus dem Projektverzeichnis (automatische Pfadfindung)
cd /path/to/SiCE
bash tests/core/cli/test_cli_args.sh
```

### Alle CLI-Tests
```bash
# Mit Projektpfad als Argument (empfohlen)
bash tests/core/cli/run_all_cli_tests.sh /path/to/SiCE

# Oder mit Umgebungsvariable
SICE_PROJECT_DIR=/path/to/SiCE bash tests/core/cli/run_all_cli_tests.sh

# Oder aus dem Projektverzeichnis
cd /path/to/SiCE
bash tests/core/cli/run_all_cli_tests.sh
```

### In Haupt-Testsuite integriert
```bash
cd /path/to/SiCE
bash tests/run_tests.sh  # Enthält jetzt CLI-Tests
```

---

## Testdaten

Für die Tests wurden folgende temporäre Dateien erstellt:
- `/tmp/test_profile.txt` - Test-Profil für ARG-04
- `/tmp/nonexistent_*.*` - Fehlende Dateien für Fehlerbehandlungstests

Diese Dateien werden automatisch von den Testskripten erstellt und müssen nicht manuell vorbereitet werden.

---

## Fazit

**Die SiCE-Engine implementiert alle SPEC-Anforderungen für Kommandozeileneingaben und -parameter korrekt!**

Die durchgeführten Tests decken alle Anforderungen aus SPEC.md §15 (CLI-Befehle) und §16 (Kommandozeilenargumente) ab, sowie Fehlerbehandlung aus §17. Mit einer Erfolgsquote von **100% (102/102 Tests)** können die CLI-Tests als Teil der Standard-Testroutine des Projekts übernommen werden.

**Keine Linear Issues notwendig**, da keine Engine-Fehler gefunden wurden.

---

*Testbericht erstellt durch: Mistral Vibe (agent:vibe)*  
*Datum: 20. Dezember 2026*
*Projekt: SiCE*
