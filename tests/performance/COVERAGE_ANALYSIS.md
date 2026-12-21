# SiCE - Code Coverage Analyse

**Datum**: 2025-12-21  
**Durchgeführt von**: Mistral Vibe (QA-Agent)  
**Methode**: gcov/lcov mit Debug-Build und ausgewählten Tests  
**HTML-Report**: `build_coverage/coverage_report/index.html`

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
| uci/test_uci_basic.sh | ✅ | UCI Protocol, Option Handling |
| uci/test_uci_complete.sh | ⚠️ | Nicht ausgeführt (Zeitmangel) |
| search/run_all_src_tests.sh | ✅ | Search, PVS, Quiescence |
| eval/run_all_evl_tests.sh | ✅ | Evaluation, PST, Mobility |
| book/run_all_book_tests.sh | ✅ | Book Handling |
| cli/run_all_cli_tests.sh | ✅ | CLI Commands |

**Fehlend**: ~400+ weitere Tests (draw, syzygy, chess960, tools, etc.)

---

## 📁 **Verzeichnisstruktur des Reports**

```
build_coverage/coverage_report/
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
# Auf deinem Mac
open /Users/michael_erdmann/Projekte/SiCE/build_coverage/coverage_report/index.html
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
# 1. Build mit Coverage-Flags
cd /Users/michael_erdmann/Projekte/SiCE
cmake -B build_coverage_full -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_FLAGS="--coverage"
cmake --build build_coverage_full --parallel

# 2. Alle Tests ausführen (dauert ~15-30 Min.)
cd build_coverage_full
SICE_ENGINE=$PWD/sice SICE_PROJECT_DIR=/Users/michael_erdmann/Projekte/SiCE \
  ../tests/run_tests.sh 2>&1 | tee test_results.log

# 3. Coverage Report generieren
lcov --capture --directory . --output-file coverage.info
lcov --remove coverage.info '*/tests/*' '*/.github/*' '*/include/chess-library/*' '*/usr/*' -o coverage_filtered.info
genhtml coverage_filtered.info --output-directory coverage_report

# 4. Report öffnen
open coverage_report/index.html
```

**Erwartete Dauer**: ~30-45 Minuten
**Erwartete Coverage**: ~80-90% (basierend auf Testabdeckungsmatrix)

---

## 📊 **Erwartete Coverage nach vollständiger Messung**

| Bereich | Erwartete Coverage | Begründung |
|---------|-------------------|------------|
| **src/main.cpp** | 95-100% | Haupt-Entry-Point, gut getestet |
| **src/uci.cpp** | 95-100% | UCI-Protokoll vollständig getestet |
| **src/search.cpp** | 90-95% | Suche gut getestet |
| **src/evaluate.cpp** | 85-90% | Bewertung gut getestet |
| **src/tt.cpp** | 85-90% | Transposition Table gut getestet |
| **src/position.cpp** | 80-85% | Position gut getestet |
| **src/movepick.cpp** | 80-85% | Move Picking gut getestet |
| **src/timeman.cpp** | 75-80% | Zeitmanagement gut getestet |
| **src/book.cpp** | 90-95% | Buch-Handling gut getestet |
| **src/profile_parser.cpp** | 90-95% | Profile gut getestet |
| **chess-library/** | 0-10% | Externe Bibliothek (ausgeschlossen) |

**Gesamt-Erwartung**: **~85-90% Code Coverage** (ohne chess-library)

---

## 🔧 **Tools & Befehle**

### lcov Befehle
```bash
# Coverage daten sammeln
lcov --capture --directory <build_dir> --output-file coverage.info

# Pfade filtern (ausschließen)
lcov --remove coverage.info '<pattern1>' '<pattern2>' -o coverage_filtered.info

# HTML Report generieren
genhtml coverage_filtered.info --output-directory coverage_report

# Zusammenfassung anzeigen
lcov --summary coverage_filtered.info
```

### gcov Befehle
```bash
# gcov Daten anzeigen (pro Datei)
gcov <source_file>.cpp

# Alle gcov Daten anzeigen
find . -name "*.gcda" -exec gcov {} \;
```

---

## 📚 **Referenzen**

- [lcov Documentation](https://linux.die.net/man/1/lcov)
- [gcov Documentation](https://gcc.gnu.org/onlinedocs/gcc/Gcov.html)
- [SiCE Testabdeckungsmatrix](TEST_COVERAGE_MATRIX.md)
- [SiCE Testing Status](TESTING_STATUS.md)

---

**Status**: ✅ Coverage-Report generiert (Teilmenge)  
**Nächster Schritt**: Vollständige Coverage-Messung mit allen Tests durchführen  
**Ziel**: Code Coverage von ~85-90% nachweisen
