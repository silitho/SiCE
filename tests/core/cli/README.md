# SiCE - CLI Tests

Dieses Verzeichnis enthält Tests für die Kommandozeilen-Argumente und -Befehle der SiCE-Engine.

## Verzeichnisstruktur

```
cli/
├── README.md              # Diese Datei
├── run_all_cli_tests.sh   # Führt alle CLI-Tests aus
├── test_cli_args.sh      # Tests für Kommandozeilenargumente (ARG-01 bis ARG-10)
├── test_cli_commands.sh   # Tests für Konsolenbefehle (CLI-01 bis CLI-13)
└── test_cli_errors.sh     # Tests für Fehlerbehandlung (ERR-01 bis ERR-07)
```

## SPEC-Abdeckung

### ARG-01 bis ARG-10: Kommandozeilenargumente

| SPEC-ID | Beschreibung | Testskript |
|---------|--------------|------------|
| ARG-01 | `--help` / `-h` zeigt Gebrauchsanweisung | test_cli_args.sh |
| ARG-02 | `--version` / `-v` zeigt Version | test_cli_args.sh |
| ARG-03 | `--hash <MB>` und `--threads <n>` setzen Optionen | test_cli_args.sh |
| ARG-04 | `--profile <Datei>` lädt Personality-Profil | test_cli_args.sh |
| ARG-05 | `--book <Datei>` setzt MainBookFile und OwnBook | test_cli_args.sh |
| ARG-06 | `--syzygy <Pfad>` setzt SyzygyPath | test_cli_args.sh |
| ARG-07 | `--option "<Name>=<Wert>"` setzt UCI-Option | test_cli_args.sh |
| ARG-08 | Parameter werden von links nach rechts angewendet | test_cli_args.sh |
| ARG-09 | Befehle: bench, perft, divide, eval, epd, makebook, annotate, datagen, tune | test_cli_args.sh |
| ARG-10 | Ungültiger Aufruf → Fehler auf stderr, Exit-Code 2 | test_cli_args.sh |

### CLI-01 bis CLI-13: Konsolenmodus-Befehle

| SPEC-ID | Beschreibung | Testskript |
|---------|--------------|------------|
| CLI-01 | `new` - neue Partie, Startstellung | test_cli_commands.sh |
| CLI-02 | `<Zug>` - Zug in SAN oder UCI | test_cli_commands.sh |
| CLI-03 | `undo` - nimmt letzten Halbzug zurück | test_cli_commands.sh |
| CLI-04 | `fen [<FEN>]` - FEN anzeigen/setzen | test_cli_commands.sh |
| CLI-05 | `go` - SiCE spielt Seite am Zug | test_cli_commands.sh |
| CLI-06 | `level <Sekunden>` / `level depth <n>` - Bedenkzeit | test_cli_commands.sh |
| CLI-07 | `d` / `print` - Brett, FEN, Schlüssel anzeigen | test_cli_commands.sh |
| CLI-08 | `flip` - Brett aus anderer Sicht | test_cli_commands.sh |
| CLI-09 | `profile <Datei>` - Profil laden | test_cli_commands.sh |
| CLI-10 | `force` - manuelle Eingabe beider Seiten | test_cli_commands.sh |
| CLI-11 | `help` - listet alle Befehle | test_cli_commands.sh |
| CLI-12 | Darstellung - ASCII-Brett | test_cli_commands.sh |
| CLI-13 | Partieende - Matt, Patt, Remis | test_cli_commands.sh |

### ERR-01 bis ERR-07: Fehlerbehandlung

| SPEC-ID | Beschreibung | Testskript |
|---------|--------------|------------|
| ERR-01 | Ungültige FEN → Fehler | test_cli_errors.sh |
| ERR-02 | Illegaler Zug → Fehler | test_cli_errors.sh |
| ERR-03 | Unbekannte Option → Fehler | test_cli_errors.sh |
| ERR-04 | Ungültiger Wert → Fehler | test_cli_errors.sh |
| ERR-05 | Fehlende Datei → Fehler | test_cli_errors.sh |
| ERR-06 | Leere Zeilen/Leerzeichen → toleriert | test_cli_errors.sh |
| ERR-07 | Robustheit - kein Absturz | test_cli_errors.sh |
| UCI-15 | Unbekannte Befehle → ignoriert | test_cli_errors.sh |

## Testausführung

### Einzelnes Testskript

Die Testskripte können auf verschiedene Arten ausgeführt werden:

```bash
# Methode 1: Mit Projektpfad als Argument (empfohlen)
cd /path/to/SiCE
bash tests/core/cli/test_cli_args.sh /path/to/SiCE

# Methode 2: Mit Umgebungsvariable
cd /path/to/SiCE
SICE_PROJECT_DIR=$(pwd) bash tests/core/cli/test_cli_args.sh

# Methode 3: Aus dem Projektverzeichnis (wenn Pfad automatisch gefunden wird)
cd /path/to/SiCE
bash tests/core/cli/test_cli_args.sh

# CLI-Befehle testen
bash tests/core/cli/test_cli_commands_simple.sh /path/to/SiCE

# Fehlerbehandlung testen
bash tests/core/cli/test_cli_errors.sh /path/to/SiCE
```

### Alle CLI-Tests

```bash
# Alle CLI-Tests ausführen (mit Projektpfad)
bash tests/core/cli/run_all_cli_tests.sh /path/to/SiCE

# Oder mit Umgebungsvariable
SICE_PROJECT_DIR=/path/to/SiCE bash tests/core/cli/run_all_cli_tests.sh
```

**Hinweis:** Falls der Fehler "CMake configuration failed" auftritt, liegt das daran, dass das Skript den Projektordner nicht findet. Geben Sie den Projektordner als erstes Argument an oder setzen Sie die Umgebungsvariable `SICE_PROJECT_DIR`.

### Integration in Haupt-Testsuite

Die CLI-Tests können in die Haupt-Testsuite integriert werden, indem in `tests/run_tests.sh` folgende Zeile hinzugefügt wird:

```bash
run_test_dir "cli" "ARG-01, ARG-02, ..., ARG-10, CLI-01, ..., CLI-13, ERR-01, ..., ERR-07"
```

## Voraussetzungen

- SiCE Engine muss gebaut sein: `cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release`
- bash für die Ausführung der Testskripte
- Standard-Unix-Tools (grep, sed, etc.)

## Testkategorien

### 1. Gültige Eingaben
- Alledocumentierten CLI-Optionen und -Befehle
- Korrekte Parameter und Werte
- Kombinationen von Optionen
- Alle Konsolenbefehle mit korrekter Syntax

### 2. Ungültige Eingaben (Fehlerfälle)
- Unbekannte Optionen und Befehle
- Fehlende Parameter
- Ungültige Parameterwerte (Text statt Zahl, außerhalb des Bereichs)
- Ungültige FEN-Strings
- Illegale Züge
- Fehlende Dateien

### 3. Randfälle
- Leere Eingaben
- Mehrfache Leerzeichen
- Leere Zeilen
- Sehr große/s Sehr kleine Werte
- Spezielle Zeichen in Parametern
- Kombination von gültigen und ungültigen Befehlen

## Exit-Codes

Die Tests verwenden die folgenden Exit-Codes:
- **0**: Test erfolgreich (PASS)
- **1**: Test fehlgeschlagen (FAIL)
- **2**: Ungültiger Aufruf ( für ARG-10 Tests)

## Testdaten

Für einige Tests werden temporäre Dateien erstellt:
- `/tmp/test_profile.txt` - Test-Profil für ARG-04
- `/tmp/nonexistent_*.*` - Fehlende Dateien für ERR-05 Tests

Diese Dateien werden automatisch erstellt und müssen nicht manuell vorbereitet werden.

## Typische Probleme und Lösungen

### Problem: Engine nicht gefunden
```
❌ Engine not found: /path/to/SiCE/build/sice
```
**Lösung**: Baue die Engine zuerst:
```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release
```

### Problem: Exit-Code Stimmt nicht
```
✗ FAIL (exit=1, expected=0)
```
**Lösung**: Prüfe, ob die Engine korrekt funktioniert und die erwartete Ausgabe produziert.

### Problem: Ausgabe enthält nicht erwarteten Text
```
✗ FAIL
  Expected: some text
  Got: different text
```
**Lösung**: Prüfe die tatsächliche Ausgabe der Engine und passe die Tests an, falls die Engine korrekt arbeitet.

## Integration mit CI/CD

Für die Integration in Continuous Integration:

```yaml
# Beispiel für GitHub Actions
- name: Run CLI Tests
  run: |
    cd SiCE
    cmake -B build -DCMAKE_BUILD_TYPE=Release
    cmake --build build --config Release
    bash tests/core/cli/run_all_cli_tests.sh
```

## Fehlerberichte

Wenn Tests fehlschlagen, bitte:
1. Die genaue Fehlermeldung notieren
2. Das Testskript und den spezifischen Test identifizieren
3. Die tatsächliche Ausgabe der Engine aufzeichnen
4. Ein Issue in Linear mit allen Informationen erstellen

## siehe auch

- [../README.md](../README.md) - Haupt-Testdokumentation
- [../../docs/SPEC.md](../../docs/SPEC.md) - Spezifikation (ARG-01 bis ARG-10, CLI-01 bis CLI-13)
