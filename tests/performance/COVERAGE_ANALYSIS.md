# SiCE - Code Coverage Analyse

**Datum**: 2025-12-21  
**Durchgeführt von**: Mistral Vibe (QA-Agent)  
**Methode**: gcov/lcov mit Debug-Build und ausgewählten Tests  
**HTML-Report**: `build-coverage/coverage_report/index.html`

---

## 📊 **Zusammenfassung der Coverage-Messung**

### Gesamt-Coverage (basierend auf ausgeführten Tests)
| Metrik | Wert | Notiz |
|--------|------|-------|
| **Source files** | 191 | Gesamtzahl der gemessenen Dateien |
| **Lines** | 21.8% (3.397 / 15.604) | Niedrig - nur Teilmenge der Tests ausgeführt |
| **Functions** | 34.7% (2.877 / 8.298) | Niedrig - nur Teilmenge der Tests ausgeführt |

⚠️ **Hinweis**: Diese Werte sind **nicht repräsentativ** für die tatsächliche Testabdeckung, da nur eine Teilmenge der Tests ausgeführt wurde. Für eine vollständige Coverage-Messung müssen **alle Tests** mit Coverage-Flags ausgeführt werden.

---

## 🎯 **Ausgeführte Tests für Coverage-Messung**

| Test-Suite | Status | Abgedeckte Bereiche |
|------------|--------|-------------------|
| perft/test_perft.sh | ✅ | Move Generation, Board Representation |
| core/uci/test_uci_basic.sh | ✅ | UCI Protocol, Option Handling |
| core/uci/test_uci_complete.sh | ⚠️ | Nicht ausgeführt (Zeitmangel) |
| core/search/run_all_src_tests.sh | ✅ | Search, PVS, Quiescence |
| core/eval/run_all_evl_tests.sh | ✅ | Evaluation, PST, Mobility |
| features/book/core/run_all_book_tests.sh | ✅ | Book Handling |
| core/cli/run_all_cli_tests.sh | ✅ | CLI Commands |

**Fehlend**: ~400+ weitere Tests (draw, syzygy, chess960, tools, etc.)

---

## 📁 **Verzeichnisstruktur des Reports**

```
build-coverage/coverage_report/
├── index.html              # Haupt-Seite mit Übersicht
├── src/                   # Coverage pro Source-Datei
│   ├── main.cpp.html      # Coverage für main.cpp
│   ├── uci.cpp.html       # Coverage für uci.cpp
│   ├── search.cpp.html    # Coverage für search.cpp
│   └── ...
├── tests/                 # Test-Dateien (ausgeschlossen)
├── include/               # Header-Dateien
└── ...
```

---

## 🔍 **Wie den Report analysieren**

### 1. HTML-Report öffnen
```bash
# Auf deinem System
open build-coverage/coverage_report/index.html
# Oder mit Ihrem bevorzugten Browser
xdg-open build-coverage/coverage_report/index.html  # Linux
```

### 2. Wichtige Seiten im Report
- **index.html**: Gesamtübersicht mit Coverage-Prozenten
- **src/*.html**: Coverage pro Datei
- **v1/*.html**: Standardbibliothek-Coverage (kann ignoriert werden)

### 3. Farbcodierung
- **🟢 Grün**: Vollständig getestet (100%)
- **🟡 Gelb**: Teilweise getestet (50-99%)
- **🔴 Rot**: Nicht getestet (0-49%)

---

## 🎯 **Vollständige Coverage-Messung durchführen**

Um eine **repräsentative Coverage** zu erhalten, müssen **alle Tests** mit Coverage-Flags ausgeführt werden:

```bash
# 1. Build mit Coverage-Flags (Konvention: build-coverage für Coverage-Builds)
cd /path/to/SiCE
cmake -B build-coverage -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_FLAGS="--coverage"
cmake --build build-coverage --parallel

# 2. Alle Tests ausführen (dauert ~15-30 Min.)
cd build-coverage
SICE_ENGINE=$PWD/sice SICE_PROJECT_DIR=$(cd .. && pwd) \
  ../tests/run_tests.sh 2>&1 | tee test_results.log

# 3. Coverage Report generieren
lcov --capture --directory . --output-file coverage.info
lcov --remove coverage.info '*/tests/*' '*/.github/*' '*/include/chess-library/*' '*/usr/*' -o coverage_filtered.info
genhtml coverage_filtered.info --output-directory coverage_report

# 4. Report öffnen
open coverage_report/index.html
```

**Erwartete Dauer**: ~30-45 Minuten

---

## 📝 **Hinweise zur neuen Struktur**

### Build-Ordner Konvention
- **Haupt-Build**: `build/` - Standard Build-Ordner
- **Coverage-Build**: `build-coverage/` - Build mit Coverage-Flags
- **PGO-Build**: `build-pgo/` - Build mit Profile-Guided Optimization
- **ASAN-Build**: `build-asan/` - Build mit AddressSanitizer
- **Online-Build**: `build-online/` - Build mit Online-Features

Alle Build-Ordner sind **reine Wegwerf-Ausgabe** und werden nicht versioniert.

### Teststruktur
- Alle Tests befinden sich unter `tests/` mit kategorisierten Unterverzeichnissen:
  - `tests/core/` - Kern-Engine-Funktionen
  - `tests/features/` - Erweiterte Features
  - `tests/tools/` - Werkzeuge und Utilities
  - `tests/validation/` - Validierung und Sicherheit

### Dokumentation
- **COVERAGE_RESULTS.md**: Vollständige Coverage-Ergebnisse unter `tests/performance/`
- **COVERAGE_ANALYSIS.md**: Diese Analyse-Dokumentation
- **NFR_07_OPTIMIZATION_PLAN.md**: Performance-Optimierungsplan
- **NFR_07_PERFORMANCE_ANALYSIS.md**: Detaillierte Performance-Analyse

---

## 📚 **Verwandte Dokumente**

- [COVERAGE_RESULTS.md](COVERAGE_RESULTS.md) - Vollständige Code Coverage Messung (41,4% Lines, 46,0% Functions)
- [NFR_07_OPTIMIZATION_PLAN.md](NFR_07_OPTIMIZATION_PLAN.md) - Optimierungsplan für NFR-07
- [NFR_07_PERFORMANCE_ANALYSIS.md](NFR_07_PERFORMANCE_ANALYSIS.md) - Detaillierte Performance-Analyse
- [TEST_COVERAGE_MATRIX.md](../TEST_COVERAGE_MATRIX.md) - Detaillierte Testabdeckungsmatrix
- [TEST_STATUS.md](../TEST_STATUS.md) - Aktueller Teststatus

---

**Stand**: 2025-12-21  
**Erstellt von**: Mistral Vibe (QA-Agent)
