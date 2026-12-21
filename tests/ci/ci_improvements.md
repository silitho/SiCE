# SiCE - CI-Pipeline Verbesserungen

## Aktueller Stand

Die CI-Pipeline in `.github/workflows/ci.yml` ist bereits gut aufgebaut mit:
- **Build**: Linux (x86-64 AVX2, generic), macOS (Apple Silicon), Windows
- **Signature Check**: Gleicher bench-Nodes-Zähler auf allen Plattformen
- **Release**: Automatische Release-Erstellung für Tags
- **Functional Tests**: Perft, UCI Basic, Search, Eval, Profile, etc.
- **Additional Tests**: Buch, Syzygy, Draw, XBoard, Tools, etc.

## Identifizierte Verbesserungspotenziale

### 1. Fehlende Testabdeckung in CI

| Testkategorie | Aktuell in CI | SPEC-ID | Priorität |
|---------------|---------------|---------|-----------|
| **UCI-14** (currmove) | ❌ Nein | UCI-14 | Hoch |
| **UCI-15** (unbekannte Befehle) | ❌ Nein | UCI-15 | Hoch |
| **PRF-10** (<empty>) | ❌ Nein | PRF-10 | Hoch |
| **Fuzz-Tests** (ERR-07) | ❌ Nein | ERR-07 | Hoch |
| **Performance-Tests** | ❌ Nein | NFR-07, NFR-08 | Hoch |
| **Sicherheitstests** | ❌ Nein | - | Mittel |
| **Tournament-Tests** | ❌ Nein | NFR-05, NFR-10 | Mittel |

### 2. Performance-Tests fehlen

**NFR-07**: NPS ≥ 3.000.000 (aktuell: ~1.9M)
**NFR-08**: Lazy-SMP Skalierung ≥ 1.5x (aktuell: 4.09x ✅)

Die Performance-Tests sollten in der CI laufen, um Regressions zu erkennen.

### 3. Langläufer-Tests fehlen

**TIM-09**: 1000 Partien ohne Zeitüberschreitung
**NFR-04**: Taktik-Suite ≥ 80% (aktuell: 95% ✅)
**NFR-05**: Elo-Meilensteine

Diese Tests dauern zu lange für die Standard-CI, sollten aber auf Anfrage oder in Nightly-Builds laufen.

---

## Vorschläge für CI-Verbesserungen

### Phase 1: Sofort umsetzbar (1-2 Wochen)

#### 1.1 Neue Tests in CI integrieren

**Änderung in `.github/workflows/ci.yml`:**

```yaml
# In test-functional Job hinzufügen:
- name: Run UCI-14/15 Tests
  run: |
    cd tests/uci && ./run_all_uci_14_15_tests.sh
  timeout-minutes: 5

- name: Run PRF-10 Test
  run: |
    cd tests/profile && ./run_prf_10_test.sh
  timeout-minutes: 5
```

#### 1.2 Fuzz-Tests hinzufügen (ERR-07)

Neuer Job:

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
    
    - name: Install coreutils
      run: sudo apt-get update && sudo apt-get install -y coreutils
    
    - name: Set up environment
      run: |
        echo "SICE_ENGINE=$(pwd)/build/sice" >> $GITHUB_ENV
        echo "SICE_PROJECT_DIR=$(pwd)" >> $GITHUB_ENV
    
    - name: Run Fuzz Tests (5000 commands)
      run: |
        cd tests/fuzz
        ./fuzz_test.sh 5000
      timeout-minutes: 10
```

#### 1.3 Sicherheitstests hinzufügen

Neuer Job:

```yaml
security-test:
  name: Security Tests
  needs: build
  runs-on: ubuntu-latest
  timeout-minutes: 10
  steps:
    - uses: actions/checkout@v4
    
    - name: Download build artifact
      uses: actions/download-artifact@v4
      with:
        name: sice-linux-x86-64
        path: build
    
    - name: Make executable
      run: chmod +x build/sice
    
    - name: Install valgrind
      run: sudo apt-get update && sudo apt-get install -y valgrind
    
    - name: Run Valgrind Tests
      run: |
        cd tests/security
        ./run_security_tests.sh
      timeout-minutes: 10
```

### Phase 2: Mittelfristig (2-4 Wochen)

#### 2.1 Performance-Tests in CI integrieren

Neuer Job:

```yaml
performance-test:
  name: Performance Tests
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
    
    - name: Set up environment
      run: |
        echo "SICE_ENGINE=$(pwd)/build/sice" >> $GITHUB_ENV
        echo "SICE_PROJECT_DIR=$(pwd)" >> $GITHUB_ENV
    
    - name: Run Performance Tests (Kategorie A)
      run: |
        cd tests/performance
        ./test_nfr02_nps.sh
        ./test_src06_determinism.sh
        ./test_nfr06_memory.sh
      timeout-minutes: 5
    
    - name: Run SMP Scaling Test (NFR-08)
      run: |
        cd tests/performance
        ./test_nfr08_smp_scaling.sh
      timeout-minutes: 5
    
    - name: Store Performance Results
      run: |
        mkdir -p performance_results
        cp tests/performance/results_*.txt performance_results/
      if: always()
    
    - uses: actions/upload-artifact@v4
      with:
        name: performance-results
        path: performance_results
      if: always()
```

#### 2.2 Benchmark-Signatur überwachen

Erweiterung des build-Jobs:

```yaml
- name: Bench signature check
  run: |
    CURRENT_BENCH=$(grep '^Nodes:' bench.txt | awk '{print $2}')
    # Compare with expected signature from CHANGELOG or previous build
    # This could be extended to fail if bench changes unexpectedly
    echo "Current bench signature: $CURRENT_BENCH"
    echo "bench_signature=$CURRENT_BENCH" >> $GITHUB_OUTPUT
```

### Phase 3: Langfristig (4-8 Wochen)

#### 3.1 Nightly Builds mit Langläufer-Tests

Neue Workflow-Datei: `.github/workflows/nightly.yml`

```yaml
name: Nightly Tests

on:
  schedule:
    - cron: '0 2 * * *'  # 2:00 Uhr UTC
  workflow_dispatch:

jobs:
  long-running-tests:
    name: Long Running Tests
    runs-on: ubuntu-latest
    timeout-minutes: 60
    steps:
      - uses: actions/checkout@v4
      
      - name: Build
        run: |
          cmake -B build -DCMAKE_BUILD_TYPE=Release
          cmake --build build --config Release --target sice --parallel
      
      - name: Run TIM-09 Test (1000 games)
        run: |
          cd tests/timing
          ./test_tim_09.sh
        timeout-minutes: 30
        if: false  # Aktuell deaktiviert, da zu lang
      
      - name: Run Fuzz Test (10000 commands)
        run: |
          cd tests/fuzz
          ./fuzz_test.sh 10000
        timeout-minutes: 30
      
      - name: Run Tournament Tests
        run: |
          cd tests/validation/tournaments
          python3 tools/run_match.py sice_vs_all --manager fastchess --games 100
        timeout-minutes: 30
```

#### 3.2 Testabdeckungs-Badge

Automatische Berechnung der Testabdeckung:

```yaml
test-coverage:
  name: Test Coverage
  needs: [test-functional, fuzz-test, security-test, performance-test]
  runs-on: ubuntu-latest
  steps:
    - name: Calculate coverage
      run: |
        # Count total tests
        TOTAL_TESTS=$(find tests -name "*.sh" -type f | wc -l)
        # Count passed tests (from test results)
        # This would need to be tracked in the test scripts
        PASSED_TESTS=$(grep -r "PASS" tests/results/*.md 2>/dev/null | wc -l || echo "0")
        COVERAGE=$((PASSED_TESTS * 100 / TOTAL_TESTS))
        echo "Test coverage: ${COVERAGE}%"
        echo "coverage=${COVERAGE}" >> $GITHUB_OUTPUT
    
    - name: Create badge
      run: |
        # Use shields.io to create a badge
        echo "Creating test coverage badge..."
        # This would upload to a badge service or commit to repo
```

#### 3.3 Automatische Test-Dokumentation

Erstelle eine automatische Test-Dokumentation aus den Testergebnissen:

```yaml
test-documentation:
  name: Test Documentation
  needs: [test-functional, performance-test, fuzz-test]
  runs-on: ubuntu-latest
  steps:
    - name: Generate test report
      run: |
        # Collect test results
        mkdir -p test_report
        cp tests/results/*.md test_report/
        
        # Generate HTML report
        cat > test_report/index.html << 'EOF'
        <!DOCTYPE html>
        <html>
        <head><title>SiCE Test Report</title></head>
        <body>
          <h1>SiCE Test Report</h1>
          <p>Generated: $(date)</p>
          <h2>Test Results</h2>
          <ul>
            <li><a href="TEST_STATUS.md">Test Status</a></li>
          </ul>
        </body>
        </html>
        EOF
      
    - uses: actions/upload-pages-artifact@v3
      with:
        name: test-report
        path: test_report
```

---

## Konkrete Implementierung

### Schritt 1: Neue Tests in bestehende CI integrieren

**Datei: `.github/workflows/ci.yml`**

In den `test-functional` Job hinzufügen:

```yaml
- name: Run New UCI Tests
  run: |
    cd tests/uci && ./run_all_uci_14_15_tests.sh
  timeout-minutes: 5

- name: Run PRF-10 Test
  run: |
    cd tests/profile && ./run_prf_10_test.sh
  timeout-minutes: 5
```

### Schritt 2: Fuzz-Tests als separaten Job hinzufügen

**Nach dem `test-functional` Job:**

```yaml
fuzz-test:
  name: Fuzz Testing
  needs: build
  runs-on: ubuntu-latest
  timeout-minutes: 15
  steps:
    - uses: actions/checkout@v4
    
    - name: Download Linux build
      uses: actions/download-artifact@v4
      with:
        name: sice-linux-x86-64
        path: build
    
    - name: Make executable
      run: chmod +x build/sice
    
    - name: Install dependencies
      run: sudo apt-get update && sudo apt-get install -y coreutils
    
    - name: Set environment
      run: |
        echo "SICE_ENGINE=$(pwd)/build/sice" >> $GITHUB_ENV
        echo "SICE_PROJECT_DIR=$(pwd)" >> $GITHUB_ENV
    
    - name: Run Fuzz Test (5000 commands)
      run: |
        cd tests/fuzz
        ./fuzz_test.sh 5000
      timeout-minutes: 10
```

### Schritt 3: Performance-Tests als separaten Job hinzufügen

**Nach dem `fuzz-test` Job:**

```yaml
performance-test:
  name: Performance Tests
  needs: build
  runs-on: ubuntu-latest
  timeout-minutes: 10
  steps:
    - uses: actions/checkout@v4
    
    - name: Download Linux build
      uses: actions/download-artifact@v4
      with:
        name: sice-linux-x86-64
        path: build
    
    - name: Make executable
      run: chmod +x build/sice
    
    - name: Set environment
      run: |
        echo "SICE_ENGINE=$(pwd)/build/sice" >> $GITHUB_ENV
        echo "SICE_PROJECT_DIR=$(pwd)" >> $GITHUB_ENV
    
    - name: Run NPS Test (NFR-02)
      run: |
        cd tests/performance
        ./test_nfr02_nps.sh
      timeout-minutes: 2
    
    - name: Run Determinism Test (SRC-06)
      run: |
        cd tests/performance
        ./test_src06_determinism.sh
      timeout-minutes: 2
    
    - name: Run SMP Scaling Test (NFR-08)
      run: |
        cd tests/performance
        ./test_nfr08_smp_scaling.sh
      timeout-minutes: 5
```

### Schritt 4: Workflow-Dispatch Option für Langläufer hinzufügen

**Erweiterung der `on:` Sektion:**

```yaml
on:
  push:
    branches: ["**"]
    tags: ["v*"]
  pull_request:
  workflow_dispatch:
    inputs:
      run_all_tests:
        description: 'Run all tests including long-running'
        required: false
        default: false
        type: boolean
      run_performance:
        description: 'Run performance tests'
        required: false
        default: false
        type: boolean
      run_fuzz:
        description: 'Run fuzz tests'
        required: false
        default: false
        type: boolean
```

Dann in den Jobs:

```yaml
jobs:
  fuzz-test:
    if: github.event.inputs.run_fuzz == 'true' || github.event_name != 'workflow_dispatch'
    ...
  
  performance-test:
    if: github.event.inputs.run_performance == 'true' || github.event_name != 'workflow_dispatch'
    ...
```

---

## Erwartete Ergebnisse

### Nach Phase 1 (2 Wochen)

- ✅ UCI-14, UCI-15, PRF-10 Tests in CI
- ✅ Fuzz-Tests in CI (5.000 Befehle)
- ✅ Sicherheitstests in CI
- **Testabdeckung**: ~85% → ~90%

### Nach Phase 2 (4 Wochen)

- ✅ Performance-Tests in CI
- ✅ Benchmark-Signatur-Überwachung
- **Testabdeckung**: ~90% → ~95%

### Nach Phase 3 (8 Wochen)

- ✅ Nightly Builds mit Langläufer-Tests
- ✅ Automatische Test-Dokumentation
- ✅ Testabdeckungs-Badge
- **Testabdeckung**: ~95% → 100%

---

## Zusammenfassung der Änderungen

### Dateien zu erstellen:
1. ✅ `tests/tools/fuzz/generate_random_uci.sh` - erstellt
2. ✅ `tests/tools/fuzz/generate_random_fen.sh` - erstellt
3. ✅ `tests/tools/fuzz/fuzz_test.sh` - erstellt
4. ✅ `tests/tools/fuzz/run_all_fuzz_tests.sh` - erstellt
5. ✅ `tests/tools/fuzz/README.md` - erstellt
6. ✅ `tests/core/uci/test_uci_14_currmove.sh` - erstellt
7. ✅ `tests/core/uci/test_uci_15_unknown.sh` - erstellt
8. ✅ `tests/core/uci/run_all_uci_14_15_tests.sh` - erstellt
9. ✅ `tests/core/profile/test_prf_10_empty.sh` - erstellt
10. ✅ `tests/core/profile/run_prf_10_test.sh` - erstellt

### Dateien zu ändern:
1. `.github/workflows/ci.yml` - Neue Jobs hinzufügen
2. `tests/run_tests.sh` - Neue Tests integrieren (bereitsdone)

---

## Nächste Schritte

1. **Priorität 1**: Neue Tests lokal testen
   ```bash
   cd tests/uci && ./run_all_uci_14_15_tests.sh
   cd tests/profile && ./run_prf_10_test.sh
   cd tests/fuzz && ./run_all_fuzz_tests.sh
   ```

2. **Priorität 2**: CI-Änderungen testen
   - Änderungen in `.github/workflows/ci.yml` vornehmen
   - PR erstellen und CI-Lauf prüfen

3. **Priorität 3**: Performance-Tests integrieren
   - Performance-Test-Job hinzufügen
   - Benchmark-Signatur überwachen

4. **Priorität 4**: Langläufer-Tests planen
   - Nightly-Workflow erstellen
   - Tournament-Tests in CI integrieren

---

## Linear Issues

Folgende Issues könnten erstellt werden:

1. **ME-NEW-XX**: CI - UCI-14 und UCI-15 Tests integrieren
2. **ME-NEW-XX**: CI - PRF-10 Test integrieren
3. **ME-NEW-XX**: CI - Fuzz-Tests hinzufügen (ERR-07)
4. **ME-NEW-XX**: CI - Performance-Tests integrieren (NFR-07, NFR-08)
5. **ME-NEW-XX**: CI - Sicherheitstests hinzufügen
6. **ME-NEW-XX**: CI - Nightly Builds mit Langläufer-Tests
