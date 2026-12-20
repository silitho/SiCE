# SiCE Test Session Isolation

## Übersicht

Dieses Dokument beschreibt die Session-Isolation für SiCE Tests, die verhindert, dass sich mehrere Testsessions gegenseitig behindern, beeinflussen oder Testskripte gegenseitig überschreiben.

## Problemstellung

Ohne Isolation können folgende Probleme auftreten:

1. **Gleichzeitige Testläufe**: Mehrere Entwickler oder CI/CD-Pipelines führen Tests parallel aus
2. **Kollidierende Dateinamen**: Temporäre Dateien und Ergebnisse überschreiben sich gegenseitig
3. **Inkonsistente Ergebnisse**: Testdaten werden von anderen Sessions verändert
4. **Race Conditions**: Gleichzeitiger Zugriff auf gemeinsame Ressourcen

## Lösung: Session-Isolation

Jede Testsession bekommt:
- Eine einzigartige **Session-ID**
- Ein eigenes **Arbeitsverzeichnis**
- Eigene **Temporäre Verzeichnisse**
- Eigene **Log-Verzeichnisse**
- Eigene **Ergebnis-Verzeichnisse**

## Verzeichnisstruktur

```
/tmp/sice_sessions/
├── sice_user_20241220_143000_12345/          # Session-ID
│   ├── tmp/                                   # Temporäre Dateien
│   ├── results/                               # Testergebnisse
│   ├── logs/                                  # Log-Dateien
│   └── cache/                                 # Cache-Dateien
├── sice_user_20241220_143100_12346/
│   ├── tmp/
│   ├── results/
│   ├── logs/
│   └── cache/
└── ...
```

## Verwendung

### 1. Manuelle Session

```bash
# Session initialisieren
source tests/setup_session.sh

# Tests ausführen (automatisch mit Session-Isolation)
bash tests/run_tests.sh

# Session aufräumen (optional, wird automatisch nach 24h gelöscht)
cleanup_session
```

### 2. Session mit spezifischer ID

```bash
source tests/setup_session.sh -i my_test_session
```

### 3. Session mit custom Engine

```bash
source tests/setup_session.sh -e /path/to/sice
```

### 4. Alte Sessions aufräumen

```bash
source tests/setup_session.sh -c
```

### 5. In Skripten

```bash
#!/bin/bash
# Setup Session
source "$(dirname "$0")/tests/setup_session.sh"

# Teste ausführen
bash tests/run_tests.sh

# Aufräumen
cleanup_session
```

## Umgebungsvariablen

| Variable | Beschreibung | Standardwert |
|----------|--------------|--------------|
| `SICE_SESSION_ID` | Einzigartige Session-ID | Auto-generiert |
| `SICE_SESSION_DIR` | Session-Arbeitsverzeichnis | `$SICE_SESSIONS_BASE/$SICE_SESSION_ID` |
| `SICE_SESSION_TMP` | Session-Temp-Verzeichnis | `$SICE_SESSION_DIR/tmp` |
| `SICE_SESSION_RESULTS` | Session-Ergebnis-Verzeichnis | `$SICE_SESSION_DIR/results` |
| `SICE_SESSION_LOGS` | Session-Log-Verzeichnis | `$SICE_SESSION_DIR/logs` |
| `SICE_SESSION_CACHE` | Session-Cache-Verzeichnis | `$SICE_SESSION_DIR/cache` |
| `SICE_SESSIONS_BASE` | Basisverzeichnis für alle Sessions | `/tmp/sice_sessions` |
| `SICE_ENGINE` | Pfad zur SiCE Engine | `$PROJECT_DIR/../build/sice` |
| `SICE_PROJECT_DIR` | Projektverzeichnis | Auto-ermittelt |

## Automatische Bereitstellung

- **test_utils.sh**: Enthält Session-Isolations-Funktionen
- **run_tests.sh**: Nutzt automatisch Session-Isolation
- **Alle Testskripte**: Sollten `test_utils.sh` sourcen

## Testskript-Anpassungen

### Vorher (ohne Isolation)

```bash
#!/bin/bash
output=$(printf "uci\n" | ./sice) > /tmp/test_output.log
```

### Nachher (mit Isolation)

```bash
#!/bin/bash
source "$(dirname "$0")/test_utils.sh"

output=$(printf "uci\n" | "$ENGINE") > $(session_log_path "test_output")
```

## Best Practices

1. **Immer `test_utils.sh` sourcen**: Alle Testskripte sollten die Utility-Funktionen nutzen
2. **Session-spezifische Pfade**: Verwende `session_mktemp`, `session_log_path`, `session_result_path`
3. **Keine hartcodierten Pfade**: Vermeide `/tmp/test_*.log` - nutze Session-Pfade
4. **Umgebungsvariablen nutzen**: `$SICE_SESSION_DIR`, `$SICE_SESSION_TMP`, etc.
5. **Aufräumen**: Nutze `cleanup_session` am Ende von Testläufen

## Automatisches Cleanup

- Sessions, die älter als **24 Stunden** sind, werden automatisch gelöscht
- Das Cleanup kann manuell mit `setup_session.sh -c` ausgelöst werden
- Session-Verzeichnisse bleiben erhalten, bis sie manuell oder automatisch gelöscht werden

## Integration mit CI/CD

### GitHub Actions Beispiel

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Setup Test Session
        run: source tests/setup_session.sh -i github_actions_${{ github.run_id }}
      - name: Run Tests
        run: bash tests/run_tests.sh
      - name: Upload Test Results
        uses: actions/upload-artifact@v3
        with:
          name: test-results-${{ github.run_id }}
          path: ${{ env.SICE_SESSION_DIR }}
```

### Jenkins Beispiel

```groovy
pipeline {
    agent any
    environment {
        SICE_SESSION_ID = "jenkins_${BUILD_ID}"
    }
    stages {
        stage('Test') {
            steps {
                sh 'source tests/setup_session.sh -i ${SICE_SESSION_ID}'
                sh 'bash tests/run_tests.sh'
            }
        }
    }
    post {
        always {
            sh 'cleanup_session'
        }
    }
}
```

## Fehlerbehebung

### Problem: Session-Verzeichnis existiert nicht

```bash
# Lösung: Session manuell initialisieren
source tests/setup_session.sh
```

### Problem: Berechtigungen

```bash
# Lösung: Berechtigungen prüfen
chmod +x tests/setup_session.sh
chmod +x tests/run_tests.sh
chmod +x tests/test_utils.sh
```

### Problem: Engine nicht gefunden

```bash
# Lösung: Engine-Pfad explizit angeben
source tests/setup_session.sh -e /path/to/sice
```

## Migration existierender Tests

1. **Alle Testskripte anpassen**: `
   - `source test_utils.sh` am Anfang hinzufügen
   - Hartcodierte `/tmp/`-Pfade durch Session-Funktionen ersetzen
2. **Testaufrufe aktualisieren**:
   - `run_tests.sh` nutzt bereits Session-Isolation
3. **CI/CD-Pipelines aktualisieren**:
   - `setup_session.sh` am Anfang ausführen

## Beispiele für Testskript-Anpassungen

### Beispiel 1: Einfacher Test

**Vorher:**
```bash
#!/bin/bash
output=$(printf "uci\n" | ../build/sice) > /tmp/uci_test.log
```

**Nachher:**
```bash
#!/bin/bash
source "$(dirname "$0")/test_utils.sh"

check_engine
output=$(send_simple_command "uci")
```

### Beispiel 2: Test mit temporärer Datei

**Vorher:**
```bash
#!/bin/bash
TMP_FILE="/tmp/test_pgn.pgn"
echo "1. e4 e5" > "$TMP_FILE"
```

**Nachher:**
```bash
#!/bin/bash
source "$(dirname "$0")/test_utils.sh"

TMP_FILE=$(session_mktemp "test_pgn" ".pgn")
echo "1. e4 e5" > "$TMP_FILE"
```

### Beispiel 3: Ergebnis speichern

**Vorher:**
```bash
#!/bin/bash
echo "Test: MyTest" > /tmp/results.txt
echo "Result: PASS" >> /tmp/results.txt
```

**Nachher:**
```bash
#!/bin/bash
source "$(dirname "$0")/test_utils.sh"

save_test_result "MyTest" "PASS" "TEST-01, TEST-02" "All checks passed"
```

## Sicherheitshinweise

1. **Session-ID ist öffentlich**: Die Session-ID kann in Logs erscheinen
2. **Verzeichnisberechtigungen**: Session-Verzeichnisse haben Standard-Berechtigungen
3. **Sensible Daten**: Keine Passwörter oder API-Keys in Session-Verzeichnissen speichern
4. **Automatisches Löschen**: Sessions werden nach 24 Stunden automatisch gelöscht

## Leistung

- **Minimaler Overhead**: Session-Isolation fügt nur wenige Millisekunden hinzu
- **Keine Performance-Beeinträchtigung**: Tests laufen genauso schnell wie ohne Isolation
- **Skalierbar**: Unterstützt beliebig viele parallele Sessions

## Kompatibilität

- **Betriebssysteme**: Linux, macOS, Windows (WSL/Cygwin)
- **Shell**: Bash (andere Shells müssen angepasst werden)
- **Abwärtskompatibel**: Funktioniert auch ohne Session-Isolation (fallback auf /tmp)

## Zukunft

- **Session-Monitoring**: Tool zur Anzeige aktiver Sessions
- **Session-Wiederverwendung**: Möglichkeit, Sessions zu pausieren und fortzusetzen
- **Distributed Testing**: Unterstützung für verteilte Testläufe
