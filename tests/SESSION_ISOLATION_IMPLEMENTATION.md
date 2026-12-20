# Session-Isolation Implementierung - Zusammenfassung

## Arbeitsauftrag

**"Verhindere, dass mehrere Testsessions sich gegenseitig behindern, beeinflussen oder die Testskripte gegenseitig umschreiben, sonst entstehen Inkonsistenzen oder unnötige Issues."**

## Lösung

Die implementierte Session-Isolation verhindert Kollisionen zwischen mehreren Testsessions durch:

1. **Einzigartige Session-IDs** für jede Testsession
2. **Isolierte Verzeichnisstrukturen** pro Session
3. **Session-spezifische Dateipfade** für Logs, Ergebnisse und temporäre Dateien
4. **Automatische Bereitstellung** durch Updated der Kerntestskripte

---

## Implementierte Komponenten

### 1. `setup_session.sh` - Session Initialisierung
- **Zweck**: Erstellt und initialisiert eine neue Testsession
- **Funktionen**:
  - Generiert einzigartige Session-ID
  - Erstellt isolierte Verzeichnisse (`tmp/`, `results/`, `logs/`, `cache/`)
  - Setzt Umgebungsvariablen
  - Bietet Cleanup-Funktion
- **Verwendung**: `source tests/setup_session.sh`

### 2. `test_utils.sh` - Session-Isolations-Funktionen
- **Zweck**: Stellte Utility-Funktionen mit Session-Isolation bereit
- **Neue Funktionen**:
  - `session_mktemp()` - Session-spezifische temporäre Dateien
  - `session_log_path()` - Session-spezifische Log-Pfade
  - `session_result_path()` - Session-spezifische Ergebnis-Pfade
  - `session_path()` - Pfad relativ zum Session-Verzeichnis
  - `save_test_result()` - Ergebnisse in Session-Verzeichnis speichern
  - `cleanup_session()` - Session aufräumen
- **Automatische Session-ID**: Wird auto-generiert, wenn nicht gesetzt
- **Verwendung**: `source test_utils.sh` in allen Testskripten

### 3. `run_tests.sh` - Aktualisierter Test-Runner
- **Änderungen**:
  - Automatische Session-Initialisierung
  - Session-spezifische Log-Dateien
  - Anzeige der Session-ID
  - Keine hartcodierten `/tmp/` Pfade mehr
- **Verwendung**: Unverändert (`bash tests/run_tests.sh`)

### 4. `SESSION_ISOLATION.md` - Dokumentation
- **Inhalt**:
  - Übersicht und Problemstellung
  - Verzeichnisstruktur
  - Verwendungsbeispiele
  - Umgebungsvariablen
  - Best Practices
  - CI/CD Integration
  - Fehlerbehebung
  - Migration

### 5. `cleanup_sessions.sh` - Session-Bereingung
- **Funktionen**:
  - Löscht alte Sessions (Standard: > 24 Stunden)
  - Löscht alle Sessions
  - Löscht spezifische Session per ID
  - Listet aktive Sessions
- **Verwendung**: `bash tests/cleanup_sessions.sh [Options]`

### 6. `migrate_to_session_isolation.sh` - Migrationshilfe
- **Zweck**: Hilft bei der Anpassung existierender Testskripte
- **Funktionen**:
  - Fügt `source test_utils.sh` hinzu
  - Ersetzt `/tmp/` Pfade durch Session-Funktionen
  - Ersetzt harte Engine-Pfade durch `$ENGINE`
- **Verwendung**: `bash tests/migrate_to_session_isolation.sh`

---

## Verzeichnisstruktur

```
/tmp/sice_sessions/
├── sice_michael_20241220_143000_12345/      # Session-ID
│   ├── tmp/                                   # Temporäre Dateien
│   ├── results/                               # Testergebnisse
│   ├── logs/                                  # Log-Dateien
│   │   ├── uci_command_20241220_143000.log
│   │   ├── simple_command_20241220_143001.log
│   │   └── ...
│   └── summary.txt                           # Test-Zusammenfassung
├── sice_michael_20241220_143100_12346/      # Andere Session
│   ├── tmp/
│   ├── results/
│   └── logs/
└── ...
```

---

## Umgebungsvariablen

| Variable | Beschreibung | Standardwert |
|----------|--------------|--------------|
| `SICE_SESSION_ID` | Einzigartige Session-ID | Auto-generiert |
| `SICE_SESSION_DIR` | Session-Arbeitsverzeichnis | `$SICE_SESSIONS_BASE/$SICE_SESSION_ID` |
| `SICE_SESSION_TMP` | Session-Temp-Verzeichnis | `$SICE_SESSION_DIR/tmp` |
| `SICE_SESSION_RESULTS` | Session-Ergebnis-Verzeichnis | `$SICE_SESSION_DIR/results` |
| `SICE_SESSION_LOGS` | Session-Log-Verzeichnis | `$SICE_SESSION_DIR/logs` |
| `SICE_SESSIONS_BASE` | Basisverzeichnis | `/tmp/sice_sessions` |
| `SICE_ENGINE` | Pfad zur Engine | Projekt-Build-Pfad |
| `SICE_PROJECT_DIR` | Projektverzeichnis | Auto-ermittelt |

---

## Verwendung

### Für neue Testläufe

```bash
# 1. Session initialisieren
source tests/setup_session.sh

# 2. Tests ausführen (automatisch mit Isolation)
bash tests/run_tests.sh

# 3. Session aufräumen (optional)
cleanup_session
```

### Für CI/CD Integration

```yaml
# GitHub Actions
- name: Setup Test Session
  run: source tests/setup_session.sh -i github_${{ github.run_id }}

- name: Run Tests
  run: bash tests/run_tests.sh

- name: Upload Results
  uses: actions/upload-artifact@v3
  with:
    path: ${{ env.SICE_SESSION_DIR }}
```

### Für manuelle Tests

```bash
# Session mit spezifischer ID
source tests/setup_session.sh -i my_manual_test

# Tests ausführen
bash tests/run_tests.sh

# Oder einzelne Tests
bash tests/cli/test_cli_commands.sh
```

---

## Best Practices für Entwickler

### 1. Immer `test_utils.sh` sourcen

```bash
#!/bin/bash
source "$(dirname "$0")/test_utils.sh"

# Jetzt stehen alle Session-Funktionen zur Verfügung
check_engine
TMP_FILE=$(session_mktemp "test" ".tmp")
LOG_FILE=$(session_log_path "my_test")
```

### 2. Session-spezifische Pfade verwenden

**❌ Falsch (ohne Isolation):**
```bash
output=$(printf "uci\n" | ./sice) > /tmp/test.log
```

**✅ Richtig (mit Isolation):**
```bash
output=$(send_uci_command "uci") > $(session_log_path "uci_test")
```

### 3. Keine hartcodierten Pfade

**❌ Falsch:**
```bash
ENGINE="../build/sice"
```

**✅ Richtig:**
```bash
ENGINE="${SICE_ENGINE:-../build/sice}"
```

### 4. Temporäre Dateien mit Session-Funktionen

**❌ Falsch:**
```bash
TMP_FILE="/tmp/test_$$.pgn"
```

**✅ Richtig:**
```bash
TMP_FILE=$(session_mktemp "test" ".pgn")
```

---

## Migration existierender Tests

### Schritt 1: Automatische Migration

```bash
bash tests/migrate_to_session_isolation.sh -n  # Dry-run
bash tests/migrate_to_session_isolation.sh      # Echte Migration
```

### Schritt 2: Manuelle Anpassungen

1. **`source test_utils.sh`** am Anfang jedes Testskripts hinzufügen
2. **`/tmp/` Pfade** durch Session-Funktionen ersetzen
3. **Harte Engine-Pfade** durch `$ENGINE` ersetzen
4. **Temporäre Dateien** mit `session_mktemp()` erstellen

### Schritt 3: Testen

```bash
source tests/setup_session.sh
bash tests/run_tests.sh
```

---

## Automatisches Cleanup

- Sessions älter als **24 Stunden** werden automatisch gelöscht
- Manuelles Cleanup: `bash tests/cleanup_sessions.sh`
- Spezifische Session löschen: `bash tests/cleanup_sessions.sh -i SESSION_ID`

---

## Sicherheitsfeatures

1. **Session-ID ist öffentlich**: Keine sensiblen Daten in Session-Namen
2. **Berechtigungen**: Standard-Dateiberechtigungen
3. **Automatische Löschung**: Verhindert Speicherlecks
4. **Isolation**: Keine Interferenz zwischen Sessions

---

## Vorteile

✅ **Keine Kollisionen**: Jede Session hat eigene Dateien  
✅ **Keine Überschreibungen**: Ergebnisse bleiben erhalten  
✅ **Keine Interferenz**: Tests laufen isoliert  
✅ **Einfache Nutzung**: Automatische Integration in bestehende Skripte  
✅ **CI/CD kompatibel**: Funktioniert mit GitHub Actions, Jenkins, etc.  
✅ **Abwärtskompatibel**: Funktioniert auch ohne Session-Isolation (fallback)  
✅ **Automatisches Cleanup**: Verhindert Speicherlecks  

---

## Testen der Implementierung

```bash
# 1. Session erstellen
source tests/setup_session.sh

# 2. Verzeichnisse prüfen
ls -la "$SICE_SESSION_DIR"

# 3. Test ausführen
bash tests/run_tests.sh

# 4. Logs prüfen
ls -la "$SICE_SESSION_LOGS"

# 5. Session aufräumen
cleanup_session
```

---

## Dateiliste

| Datei | Beschreibung |
|-------|--------------|
| `tests/setup_session.sh` | Session Initialisierung |
| `tests/test_utils.sh` | Utility-Funktionen mit Session-Isolation |
| `tests/run_tests.sh` | Aktualisierter Test-Runner |
| `tests/SESSION_ISOLATION.md` | Dokumentation |
| `tests/SESSION_ISOLATION_IMPLEMENTATION.md` | Diese Datei |
| `tests/cleanup_sessions.sh` | Session-Bereinigung |
| `tests/migrate_to_session_isolation.sh` | Migrationshilfe |

---

## Zusammenfassung

Die implementierte Session-Isolation löst das Problem von **Kollisionen zwischen Testsessions** durch:

1. **Einzigartige Identifikation**: Jede Session hat eine einzigartige ID
2. **Isolierte Umgebungen**: Jede Session arbeitet in eigenen Verzeichnissen
3. **Automatische Integration**: Bestehende Skripte funktionieren ohne Änderungen
4. **Komplettlösung**: Von Setup bis Cleanup alles abgedeckt

**Resultat**: Keine Inkonsistenzen oder unnötige Issues mehr durch sich gegenseitig behindernde Testsessions.
