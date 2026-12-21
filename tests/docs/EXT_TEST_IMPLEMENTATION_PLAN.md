# SiCE - EXT-Tests Implementierungsplan

## 📋 **Fehlende EXT-Tests (31 von 64 EXT-Features)**

**Aktueller Stand**: 33 EXT-Tests in der Matrix, 64 EXT-Features in SPEC  
**Fehlend**: 31 EXT-Tests (48% der EXT-Features)

---

## 🎯 **Priorisierte Implementierungsliste**

### 🔴 **Hochpriorität (P0) - Kern-Suchfeatures (12 Tests)**

Diese Features direkt die Suchqualität und Performance beeinflussen und sind Teil der Kern-SPEC.

| # | EXT-ID | Beschreibung | Testmethode | Aufwand | Nutzen | Abhängigkeiten |
|---|--------|--------------|-------------|---------|--------|----------------|
| 1 | **EXT-26** | History-Tabellen (Counter Move, Continuation History, Capture History) | `bench` prüft reproduzierbare Knotenzahl | ⭐⭐ | ⭐⭐⭐⭐ | Compile-Schalter `CounterMoves`, `ContinuationHistory`, `CaptureHistory` |
| 2 | **EXT-29** | Singular Extensions mit Multi-Cut | `bench` prüft reproduzierbare Knotenzahl | ⭐⭐ | ⭐⭐⭐⭐ | Compile-Schalter `SingularExtension` |
| 3 | **EXT-30** | ProbCut | `bench` prüft reproduzierbare Knotenzahl | ⭐⭐ | ⭐⭐⭐⭐ | Compile-Schalter `ProbCut` |
| 4 | **EXT-31** | Internal Iterative Reduction | `bench` prüft reproduzierbare Knotenzahl | ⭐⭐ | ⭐⭐⭐⭐ | Compile-Schalter `InternalIterativeReduction` |
| 5 | **EXT-33** | Correction History | `bench` prüft reproduzierbare Knotenzahl | ⭐⭐ | ⭐⭐⭐⭐ | Compile-Schalter `CorrectionHistory` |
| 6 | **EXT-34** | Drohungen und Raum | `eval` Ausgabe prüfen | ⭐⭐⭐ | ⭐⭐⭐ | Option `PiecePressure`, `Space` |
| 7 | **EXT-35** | Figurenterme und Muster | `eval` Ausgabe prüfen | ⭐⭐⭐ | ⭐⭐⭐ | Optionen `Outposts`, `Lines`, `Pieces` |
| 8 | **EXT-36** | Remis-Skalierung und Matthilfe | `eval` Ausgabe prüfen | ⭐⭐⭐ | ⭐⭐⭐ | `Draw scale` in eval |
| 9 | **EXT-37** | Erkennung kommender Wiederholungen | `bench` prüft reproduzierbare Knotenzahl | ⭐⭐ | ⭐⭐⭐⭐ | Compile-Schalter `UpcomingRepetition` |
| 10 | **EXT-38** | Komplexität im Endspiel | `eval` Ausgabe prüfen | ⭐⭐⭐ | ⭐⭐⭐ | `Complexity` Term in eval |
| 11 | **EXT-32** | Delta Pruning (nicht übernommen) | Compile-Option prüfen | ⭐ | ⭐⭐ | Keine Code-Änderungen nötig |
| 12 | **EXT-41** | Time Odds (nicht übernommen) | Compile-Option prüfen | ⭐ | ⭐⭐ | Keine Code-Änderungen nötig |

**Empfohlene Reihenfolge**: EXT-26 → EXT-29 → EXT-30 → EXT-31 → EXT-33 → EXT-34/35/36/37/38 → EXT-32/41

**Geschätzter Aufwand**: ~2-3 Tage
**Erwarteter Nutzen**: Signifikante Verbesserung der Suchqualität-Tests

---

### 🟡 **Mittelpriorität (P1) - Wichtige Features (8 Tests)**

Diese Features sind wichtig, aber weniger kritisch oder komplexer zu testen.

| # | EXT-ID | Beschreibung | Testmethode | Aufwand | Nutzen | Abhängigkeiten |
|---|--------|--------------|-------------|---------|--------|----------------|
| 13 | **EXT-28** | Tuner-Daten und Gradienten-Tuning (`datagen`, `tuner --method adagrad`) | Befehlstests mit Exit-Codes | ⭐⭐⭐ | ⭐⭐⭐ | `tuner` Programm, `datagen` Befehl |
| 14 | **EXT-39** | Bullet-Korrektur im Zeitmanagement | Zeitmessungstest | ⭐⭐⭐ | ⭐⭐ | Optionen `Move Overhead`, `Minimum Thinking Time` |
| 15 | **EXT-42** | Modus für Benutzer ohne Syzygy | UCI-Optionen prüfen | ⭐⭐ | ⭐⭐⭐ | `SyzygyPath` leeren |
| 16 | **EXT-44** | Bitbases in der Suche | `bench` mit/ohne Bitbases | ⭐⭐ | ⭐⭐⭐ | `Bitbases` Option |
| 17 | **EXT-45** | MCTS mit Texel | Monte-Carlo Selbstspiel | ⭐⭐⭐⭐ | ⭐⭐ | `Use MCTS` Option |
| 18 | **EXT-46** | MCTS-Steuerung | Optionsprüfung | ⭐⭐ | ⭐⭐ | `MCTS Explore`, `MCTS Hash` |
| 19 | **EXT-47** | MCTS-Policy | Optionsprüfung | ⭐⭐ | ⭐⭐ | `Use MCTS` |
| 20 | **EXT-48** | MCTS-Time Management | Zeitmessungstest | ⭐⭐⭐ | ⭐⭐ | `Use MCTS` |
| 21 | **EXT-49** | MCTS-Node Limit | Optionsprüfung | ⭐⭐ | ⭐⭐ | `Use MCTS` |

**Empfohlene Reihenfolge**: EXT-28 → EXT-39 → EXT-42 → EXT-44 → EXT-45-49

**Geschätzter Aufwand**: ~1-2 Tage
**Erwarteter Nutzen**: Bessere Abdeckung der erweiterten Features

---

### 🟢 **Niedrigpriorität (P2) - Spezifische Features (11 Tests)**

Diese Features sind spezifisch oder Teil von P3-Features.

| # | EXT-ID | Beschreibung | Testmethode | Aufwand | Nutzen | Abhängigkeiten |
|---|--------|--------------|-------------|---------|--------|----------------|
| 22 | **EXT-51** | MCTS mit Texel (verdoppelt?) | Prüfen ob EXT-45 ausreichend | ⭐ | ⭐ | Keine |
| 23 | **EXT-55** | Personality Prüfung (`checkprofile`) | Befehlstest mit Exit-Code | ⭐⭐ | ⭐⭐ | `checkprofile` Befehl |
| 24 | **EXT-57** | Laufzeit-Optionen | UCI-Optionsprüfung | ⭐⭐ | ⭐ | Optionen prüfen |
| 25 | **EXT-58** | Elo-Option | UCI-Optionsprüfung | ⭐⭐ | ⭐ | Optionen prüfen |
| 26 | **EXT-59** | Beenden auf Zeitlimit | Zeitmanagementtest | ⭐⭐ | ⭐ | Optionsprüfung |
| 27 | **EXT-60** | Eingebaute Bitbases (5-Piece) | `eval` Test mit Bitbases | ⭐⭐ | ⭐⭐ | `Bitbases` Option |
| 28 | **EXT-61** | PGO-Build verbessert | Build-Test mit/ohne PGO | ⭐⭐⭐ | ⭐ | Build-System |
| 29 | **EXT-62** | NUMA und Large Pages | Optionsprüfung | ⭐⭐ | ⭐⭐ | Systemabhängig |
| 30 | **EXT-63** | Parallelisierung | Multi-Thread Test | ⭐⭐⭐ | ⭐⭐⭐ | `Threads` Option |
| 31 | **EXT-64** | Getunte Standardbewertung | `bench` Vergleich | ⭐ | ⭐ | Bereits implementiert (S SPEC) |

**Empfohlene Reihenfolge**: EXT-55 → EXT-57-59 → EXT-60 → EXT-61-64

**Geschätzter Aufwand**: ~1 Tag
**Erwarteter Nutzen**: Vollständige EXT-Abdeckung

---

## 📊 **Gesamt-Übersicht**

| Priorität | Anzahl Tests | Geschätzter Aufwand | Erwarteter Nutzen |
|-----------|--------------|---------------------|-------------------|
| **Hoch (P0)** | 12 | ~2-3 Tage | ⭐⭐⭐⭐⭐ |
| **Mittel (P1)** | 8 | ~1-2 Tage | ⭐⭐⭐⭐ |
| **Niedrig (P2)** | 11 | ~1 Tag | ⭐⭐⭐ |
| **Gesamt** | **31** | **~4-6 Tage** | **100% EXT-Abdeckung** |

---

## 🎯 **Detaillierte Implementierungsvorschläge**

### **Phase 1: Hochpriorität (P0) - Kern-Suchfeatures**

#### **EXT-26: History-Tabellen** 🔥
- **Was**: Counter Move, Continuation History, Capture History
- **Test**: `bench` mit/ohne Compile-Schalter
- **Datei**: `tests/core/search/test_ext_26_history.sh`
- **AK**: `bench` liefert reproduzierbare Knotenzahl
- **Aufwand**: ⭐⭐ (2-3 Stunden)
- **Priorität**: ⭐⭐⭐⭐⭐

#### **EXT-29: Singular Extensions mit Multi-Cut** 🔥
- **Was**: TT-Zug Verifizierung mit Nullfenster
- **Test**: `bench` mit/ohne Compile-Schalter
- **Datei**: `tests/core/search/test_ext_29_singular.sh`
- **AK**: `bench` liefert reproduzierbare Knotenzahl
- **Aufwand**: ⭐⭐ (2-3 Stunden)

#### **EXT-30: ProbCut** 🔥
- **Was**: ProbCut Pruning in Nicht-PV-Knoten
- **Test**: `bench` mit/ohne Compile-Schalter
- **Datei**: `tests/core/search/test_ext_30_probcut.sh`
- **AK**: `bench` liefert reproduzierbare Knotenzahl
- **Aufwand**: ⭐⭐ (2-3 Stunden)

#### **EXT-31: Internal Iterative Reduction** 🔥
- **Was**: Tiefe um 1 reduzieren vor Pruning
- **Test**: `bench` mit/ohne Compile-Schalter
- **Datei**: `tests/core/search/test_ext_31_iir.sh`
- **AK**: `bench` liefert reproduzierbare Knotenzahl
- **Aufwand**: ⭐⭐ (2-3 Stunden)

**Vorschlag**: Alle 4 Tests als ein Skript `test_ext_26_31_search.sh` kombinieren, da sie alle ähnlich getestet werden (bench-Vergleich).

---

### **Phase 2: Hochpriorität (Fortsetzung)**

#### **EXT-33: Correction History**
- **Was**: Korrektur der statischen Bewertung basierend auf Bauernstrukturen
- **Test**: `bench` mit/ohne Compile-Schalter
- **Datei**: `tests/core/search/test_ext_33_correction.sh`
- **AK**: `bench` liefert reproduzierbare Knotenzahl
- **Aufwand**: ⭐⭐ (2 Stunden)

#### **EXT-34-38: Bewertungsfeatures**
- **EXT-34**: Drohungen und Raum → `tests/core/eval/test_ext_34_threats.sh`
- **EXT-35**: Figurenterme und Muster → `tests/core/eval/test_ext_35_pieces.sh`
- **EXT-36**: Remis-Skalierung → `tests/core/eval/test_ext_36_draw.sh`
- **EXT-37**: Kommende Wiederholungen → `tests/core/search/test_ext_37_repetition.sh`
- **EXT-38**: Endspiel-Komplexität → `tests/core/eval/test_ext_38_complexity.sh`

**Vorschlag**: EXT-34/35/36/38 als `test_ext_34_38_eval.sh` kombinieren (alle prüfen `eval` Ausgabe). EXT-37 separat.

---

### **Phase 3: Mittelpriorität (P1)**

#### **EXT-28: Tuner-Daten und Gradienten-Tuning**
- **Was**: `datagen` und `tuner --method adagrad` Befehle
- **Test**: Exit-Code und Ausgabe prüfen
- **Datei**: `tests/tools/tuner/test_ext_28_tuner.sh`
- **AK**:
  - `sice datagen d.epd 10` → Exit-Code 0
  - `tuner --method adagrad` → Exit-Code 0/2
  - Gleiche Ausgabe bei gleichem Seed
- **Aufwand**: ⭐⭐⭐ (4-6 Stunden, komplexe Befehle)

#### **EXT-39: Bullet-Korrektur**
- **Was**: Zeitmanagement bei sehr kurzer Bedenkzeit
- **Test**: `go wtime 1000 btime 1000` → `bestmove` nach ≤150ms
- **Datei**: `tests/core/timing/test_ext_39_bullet.sh`
- **AK**: `bestmove` nach höchstens 150 ms
- **Aufwand**: ⭐⭐⭐ (3-4 Stunden, Zeitmessung)

#### **EXT-42: Modus für Benutzer ohne Syzygy**
- **Was**: SiCE funktioniert auch ohne Syzygy-Tabellen
- **Test**: `setoption name SyzygyPath value <empty>` + Partie spielen
- **Datei**: `tests/features/syzygy/test_ext_42_no_syzygy.sh`
- **AK**: Engine funktioniert ohne Syzygy (kein Absturz)
- **Aufwand**: ⭐⭐ (2-3 Stunden)

---

### **Phase 4: Niedrigpriorität (P2)**

#### **EXT-55: Personality Prüfung**
- **Was**: `checkprofile` Befehl prüft Profil-Dateien
- **Test**: `sice checkprofile <Datei>` mit verschiedenen Dateien
- **Datei**: `tests/core/profile/test_ext_55_checkprofile.sh`
- **AK**: Exit-Code 0/1, richtige Fehlermeldungen
- **Aufwand**: ⭐⭐ (3-4 Stunden)

#### **EXT-57-59: Laufzeit-Optionen**
- **EXT-57**: Laufzeit-Optionen (unspezifiziert in SPEC)
- **EXT-58**: Elo-Option (unspezifiziert)
- **EXT-59**: Beenden auf Zeitlimit (unspezifiziert)
- **Test**: UCI-Optionsprüfung
- **Datei**: `tests/core/cli/test_ext_57_59_runtime.sh`
- **Aufwand**: ⭐⭐ (2-3 Stunden)

---

## 📈 **Priorisierte To-Do-Liste**

### **🎯 1. Woche: Kern-Suchfeatures (P0 Hochpriorität)**
- [ ] **EXT-26** History-Tabellen (bench-Test)
- [ ] **EXT-29** Singular Extensions (bench-Test)
- [ ] **EXT-30** ProbCut (bench-Test)
- [ ] **EXT-31** Internal Iterative Reduction (bench-Test)
- [ ] **EXT-33** Correction History (bench-Test)
- [ ] **EXT-37** Kommende Wiederholungen (bench-Test)

**Ziel**: ~50% der fehlenden EXT-Tests abdecken

### **🎯 2. Woche: Bewertungsfeatures (P0 Hochpriorität)**
- [ ] **EXT-34** Drohungen und Raum (eval-Test)
- [ ] **EXT-35** Figurenterme und Muster (eval-Test)
- [ ] **EXT-36** Remis-Skalierung (eval-Test)
- [ ] **EXT-38** Endspiel-Komplexität (eval-Test)

**Ziel**: ~75% der fehlenden EXT-Tests abdecken

### **🎯 3. Woche: Mittelpriorität (P1)**
- [ ] **EXT-28** Tuner-Daten (Befehlstest)
- [ ] **EXT-39** Bullet-Korrektur (Zeittest)
- [ ] **EXT-42** Modus ohne Syzygy (Options-Test)
- [ ] **EXT-44** Bitbases in Suche (bench-Test)

**Ziel**: ~90% der fehlenden EXT-Tests abdecken

### **🎯 4. Woche: Niedrigpriorität (P2)**
- [ ] **EXT-55** Personality Prüfung (Befehlstest)
- [ ] **EXT-57-59** Laufzeit-Optionen (Options-Tests)
- [ ] **EXT-60-64** Verschiedene Features (Options/Eval-Tests)

**Ziel**: **100% EXT-Abdeckung**

---

## 💡 **Empfehlungen**

### **Sofort umsetzen (1-2 Tage)**
1. **EXT-26, EXT-29, EXT-30, EXT-31** – Einfache bench-Tests, hoher Nutzen
2. **EXT-33, EXT-37** – Weitere bench-Tests
3. **EXT-34-36, EXT-38** – eval-Tests, mittlere Komplexität

**Ergebnis**: ~18 von 31 fehlenden EXT-Tests (58%) mit relativ geringem Aufwand

### **Mittelfristig (1-2 Wochen)**
4. **EXT-28, EXT-39, EXT-42, EXT-44** – Komplexere Tests

**Ergebnis**: ~24 von 31 fehlenden EXT-Tests (77%)

### **Langfristig (P3-Features)**
5. **EXT-45-49, EXT-55, EXT-57-64** – Spezifische Features

**Ergebnis**: **100% EXT-Abdeckung**

---

## 📊 **Erwartete Ergebnisse**

| Phase | Tests | EXT-Abdeckung | Aufwand |
|-------|-------|---------------|---------|
| **Aktuell** | 33/64 | **52%** | - |
| **Phase 1** | 39/64 | **61%** | ~2-3 Tage |
| **Phase 2** | 43/64 | **67%** | ~1 Tag |
| **Phase 3** | 47/64 | **73%** | ~1-2 Tage |
| **Phase 4** | 64/64 | **100%** | ~1 Tag |

**Gesamt EXT-Abdeckung**: ~52% → **100%**
**Gesamt SPEC-Abdeckung**: ~89% → **~95%+**

---

## 🎯 **Zusammenfassung**

**31 fehlende EXT-Tests** können in **4 Phasen** implementiert werden:

1. **Phase 1 (Hochpriorität)**: 6 Tests, 2-3 Tage → **~61% EXT-Abdeckung**
2. **Phase 2 (Hochpriorität)**: 4 Tests, 1 Tag → **~67% EXT-Abdeckung**
3. **Phase 3 (Mittelpriorität)**: 4 Tests, 1-2 Tage → **~73% EXT-Abdeckung**
4. **Phase 4 (Niedrigpriorität)**: 17 Tests, 1 Tag → **100% EXT-Abdeckung**

**Empfehlung**: 
- **Beginnen mit Phase 1** (Hochpriorität, Kern-Suchfeatures)
- **Dann Phase 2** (Hochpriorität, Bewertungsfeatures)
- **Pausen nach Phase 2** und Performance prüfen
- **Phase 3+4** bei Bedarf für vollständige Abdeckung

**Fokus**: Auf die **10 Hochpriorität-Tests (P0)** konzentrieren, die die wichtigsten Such- und Bewertungsfeatures abdecken.

---

**Frage**: Soll ich mit der Implementierung der Hochpriorität-Tests beginnen? 🎯
