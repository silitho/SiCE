# SiCE Optimierungsauftrag - Ergebnisse Tournament Tests (M-91, M-92)

**Version:** 2.0 - Aktualisiert mit SiCE 0.3.16 Ergebnissen
**Datum:** 20. Dezember 2026
**Linear Issue:** [ME-124](https://linear.app/merdmann/issue/ME-124/p1-sice-suchtiefe-optimieren-hauptursache-fuer-elo-verlust-gegen) - P1 Optimierungsauftrag für Claude

---

## 📊 Zusammenfassung der Testergebnisse

### Tournament-Konfiguration
- **Engines**: SiCE 0.3.16 vs Stockfish 19 vs Arasan v24.2.2 (non-NNUE)
- **Zeitkontrolle**: 40/1.0+0.1 (Banksia) - sehr schnelle Partien
- **Hardware**: macOS ARM (Apple Silicon)
- **Tabellenbasen**: Syzygy 3-4-5-6 aktiviert
- **Buch**: EPD-Format mit 4 verschiedenen Eröffnungen

---

## 🏆 Tournament Ergebnisse

### 1. SiCE 0.3.16 vs Arasan v24.2.2 (non-NNUE) - 10 Partien

| Engine | Spiele | Siege | Remis | Niederlagen | Punkte | **Elo-Differenz** |
|--------|--------|-------|-------|-------------|--------|------------------|
| **SiCE 0.3.16** | 10 | **6** | **2** | 2 | **7.0** | **+126** ✅ |
| Arasan v24.2.2 (non-NNUE) | 10 | 2 | 2 | 6 | **3.0** | **-126** |

### 2. SiCE 0.3.16 vs Stockfish 19 - 10 Partien

| Engine | Spiele | Siege | Remis | Niederlagen | Punkte | **Elo-Differenz** |
|--------|--------|-------|-------|-------------|--------|------------------|
| **Stockfish 19** | 10 | **10** | 0 | 0 | **10.0** | **+600** 😱 |
| SiCE 0.3.16 | 10 | 0 | 0 | 10 | **0.0** | **-600** |

---

## 📈 Performance-Analyse

### Suchtiefe (Kritischster Faktor!)

| Engine | Suchtiefe/Zug | NPS | Knoten/Zug | Zeit/Zug |
|--------|---------------|-----|------------|----------|
| **Stockfish 19** | **23.3** | 1,379,756 | 166K | 0.120s |
| **SiCE 0.3.16** | **14.4** | **1,838,406** | 203K | 0.110s |
| Arasan v24.2.2 | 15.2 | 792,616 | 93K | 0.118s |

**→ Suchtiefe-Lücke: Stockfish 23.3 vs SiCE 14.4 = -8.9 Halbzüge!**

### Paradox: Hoher NPS, aber niedrige Suchtiefe

- **SiCE hat höheren NPS als Stockfish** (1.84M vs 1.38M)
- **Aber erreicht nur 62% der Suchtiefe** (14.4 vs 23.3)
- **→ Algorithmus-Ineffizienz ist das Hauptproblem!**

---

## 🎯 Ursachenanalyse

### 1. **Move Ordering (Hauptverdacht)**

SiCE durchsucht mehr Knoten pro Sekunde, erreicht aber weniger Tiefe → **falsche Zugreihenfolge**

- TT-Move sollte immer zuerst sein ✓
- **Captures**: MVV-LVA (Most Valuable Victim - Least Valuable Attacker) muss korrekt sein
- **Killer Moves**: Wird SiCE die Killer Moves korrekt priorisieren?
- **History Heuristic**: Ist die History gut kalibriert?

**→ Schlechte Move Ordering führt zu vielen "bad cuts" und ineffizienter Suche**

### 2. **Pruning zu aggressiv**

- **Null Move Pruning (NMP)**: Wird zu früh geschnitten?
- **Late Move Reductions (LMR)**: Reduktionsfaktoren zu hoch?
- **Futility Pruning**: Schwellenwerte zu niedrig?

**→ SiCE pruned möglicherweise zu viele gute Züge**

### 3. **Evaluation-Funktion langsam**

- Hoher NPS deutet auf schnelle Move Generation hin
- Aber: Evaluation könnte Flaschenhals sein
- **100+ UCI-Optionen** deuten auf komplexe Evaluation
- **Incremental Evaluation fehlt wahrscheinlich**

**→ Jede Evaluation von Grund auf neu berechnen ist langsam!**

### 4. **Quiescence Search**

- Wird Quiescence Search korrekt implementiert?
- Wie viele Captures werden in Q-Search einbezogen?
- Check Extensions: Werden Schachgebote korrekt verlängert?

---

## 🔴 Priorisierte Optimierungsziele

### ⭐⭐⭐⭐⭐ **KRITISCH (Suchtiefe erhöhen - Ziel: 20-24 Halbzüge)**

#### 1. **Move Ordering optimieren**

**Maßnahmen:**
- [ ] **TT-Move immer zuerst** - bereits implementiert ✓
- [ ] **Captures nach MVV-LVA sortieren**
  ```cpp
  // MVV-LVA: victim_value[captured] - attacker_value[piece]
  int see_value = piece_value[captured] - piece_value[attacker];
  ```
- [ ] **Killer Moves (2 pro Tiefe)** - Priorität direkt nach TT-Move
- [ ] **History Heuristic verbessern**
  - Geschichte: welche Moves in dieser Position gut waren
  - Bonuse/Malus für Cutoffs

**Erwarteter Gewinn:** +2-4 Halbzüge

#### 2. **Pruning kalibrieren**

**Null Move Pruning (NMP):**
- Aktuell: Wahrscheinlich Standard-R=2 oder R=3
- **Test:** R=2+L (L = aktuelle Tiefe)
- **Verifikation:** Ab Resttiefe 13 mit Reduktionstiefe bestätigen

**Late Move Reductions (LMR):**
```cpp
// Standard LMR-Tabelle könnte zu aggressiv sein
// Test mit verschiedenen Tabellen:
// depth >= 3: reduction = 1
// depth >= 6: reduction = 2
// depth >= 8: reduction = 3
```

**Futility Pruning:**
- Aktuell: Wahrscheinlich statische Schwellen
- **Test:** Dynamische Schwellen basierend auf Material

**Erwarteter Gewinn:** +2-3 Halbzüge

#### 3. **Quiescence Search verbessern**

**Maßnahmen:**
- [ ] **Alle Captures in Q-Search einbeziehen** (nicht nur gute)
- [ ] **Check Extensions immer anwenden**
- [ ] **Stand Pat Detection** (wenn Bewertung stabil bleibt)
- [ ] **See (Static Exchange Evaluation) für alle Captures**

**Erwarteter Gewinn:** +1-2 Halbzüge

### ⭐⭐⭐ **HOCH (Evaluation beschleunigen)**

#### 4. **Incremental Evaluation implementieren**

**Aktuell:** Vollständige Evaluation bei jedem Zug
**Ziel:** Nur geänderte Teile neu bewerten

```cpp
// Pseudo-Code:
eval += material_delta;
eval += pst_delta[from];  // Alte Position
.eval += pst_delta[to];    // Neue Position
eval += mobility_delta;
// etc.
```

**Erwarteter Gewinn:** +2-4 Halbzüge (durch schnellere Evaluation)

#### 5. **Hot Paths identifizieren (Profiling)**

**Tools:**
- macOS: `perf` oder Instruments
- Linux: `perf stat`, `perf record`

**Ziele:**
- Welche Funktionen verbrauchen die meisten CPU-Zyklen?
- Wo sind die Bottlenecks?

---

## 📊 Erwarteter Impact

| Optimierung | Geschätzte Tiefe | Elo-Gewinn | Aufwand |
|-------------|------------------|------------|---------|
| Move Ordering | +2-4 Halbzüge | +50-150 Elo | Mittel |
| Pruning Kalibrierung | +2-3 Halbzüge | +50-100 Elo | Mittel |
| Better Q-Search | +1-2 Halbzüge | +20-50 Elo | Niedrig |
| Incremental Eval | +2-4 Halbzüge | +50-150 Elo | Hoch |
| Syzygy DTZ | +0.5-1 Halbzug | +10-30 Elo | Niedrig |

**Gesamtpotenzial: +200-400 Elo bei voller Suchtiefe!**

---

## 🎯 Aktuelle Metriken (SiCE 0.3.16)

### Gegen Arasan v24.2.2 (non-NNUE)
```
✅ SiCE gewinnt: 6-2-2 (7/10 Punkte)
✅ Elo: +126
✅ Suchtiefe: 15.0 vs 15.2 (fast gleich)
✅ NPS: 1.7M vs 0.8M (SiCE schneller!)
```

### Gegen Stockfish 19
```
❌ SiCE verliert: 0-0-10 (0/10 Punkte)
❌ Elo: -600
❌ Suchtiefe: 14.4 vs 23.3 (-8.9 Halbzüge!)
✅ NPS: 1.8M vs 1.4M (SiCE schneller!)
```

### Fazit
- **SiCE ist schneller als Stockfish** (NPS)
- **Aber viel weniger tief in der Suche** → Algorithmus-Problem
- **Gegen Arasan (ähnliche Tiefe) gewinnt SiCE klar**
- **Gegen Stockfish (tiefere Suche) verliert SiCE komplett**

---

## 🔧 Konkrete Code-Änderungen (Vorschläge)

### 1. Move Ordering in `search.cpp`

```cpp
// Priorisierung:
// 1. TT Move (wenn verfügbar und valid)
// 2. Captures (MVV-LVA sortiert)
// 3. Promotions
// 4. Killer Moves (2 pro Tiefe)
// 5. History Heuristic (höchste Werte zuerst)
// 6. Restliche Moves

// MVV-LVA Implementierung:
int mvv_lva_score(Piece attacker, Piece victim) {
    return piece_value[victim] * 10 - piece_value[attacker];
}
```

### 2. Pruning in `search.cpp`

```cpp
// Null Move Pruning mit Verifikation (wie Stockfish 11)
if (depth >= nmp_min_depth && !in_check && ... && !is_pv) {
    // Null Move
    score = -search(pos, depth - R - 1, ...);
    if (score >= beta) return beta;  // Cutoff
    // Verifikation ab Resttiefe nmp_min_depth
    if (depth >= nmp_verification_depth) {
        score = search(pos, depth - R, ...);
    }
}
```

### 3. Incremental Evaluation

```cpp
// In evaluate.cpp:
// Statt: eval = evaluate(position);
// Besser: eval = update_evaluation(prev_eval, position, move);

int evaluate(const Position& pos) {
    // Standard (langsam)
}

int update_evaluation(int prev_eval, const Position& pos, Move move) {
    // Schnell: nur Delta berechnen
    int delta = 0;
    delta += pst_delta(move.from(), move.to());
    delta += mobility_delta(pos, move);
    // ... andere Terme
    return prev_eval + delta;
}
```

---

## 📁 Dateien & Verzeichnisse

### Tournament-Ergebnisse
- **SiCE vs Arasan**: `results/banksia/sice_vs_arasan/`
  - `games.pgn` - Alle 10 Partien
  - `results.txt` - Zusammenfassung
  - `logs/` - Engine-Logs

- **SiCE vs Stockfish**: `results/banksia/sice_vs_stockfish/`
  - `games.pgn` - Alle 10 Partien
  - `results.txt` - Zusammenfassung
  - `logs/` - Engine-Logs

### Konfigurationen
- **Banksia**: `config/banksia/sice_vs_arasan.json`, `config/banksia/sice_vs_stockfish.json`
- **Fastchess**: `config/fastchess/sice_vs_arasan.json`, `config/fastchess/sice_vs_stockfish.json`

### Engines
- **SiCE**: `engines/sice/sice` (Version 0.3.16)
- **Stockfish**: `engines/stockfish/stockfish` (Version 19)
- **Arasan**: `engines/arasan/arasan` (Version 24.2.2, non-NNUE)

---

## 🎯 Nächste Schritte für Claude

### 1. **Profiling durchführen** (Dringend!)
```bash
# macOS
perf record -g ./sice bench
perf report

# Linux
perf stat -e cycles,instructions,cache-misses ./sice bench
```

**Ziele:**
- Hotspots identifizieren
- Bottlenecks finden
- Time in evaluate() vs search() messen

### 2. **Move Ordering analysieren**
- Loggen, welche Moves in welcher Reihenfolge untersucht werden
- TT-Move Hit-Rate messen
- Killer Move Effektivität prüfen

### 3. **Pruning kalibrieren**
- Verschiedene LMR-Tabellen testen
- NMP mit unterschiedlichen R-Werten
- Futility Pruning Schwellen testen

### 4. **Incremental Evaluation implementieren**
- Delta-Updates statt Full Evaluation
- Performance messen

---

## 📞 Zusammenfassung

**Aktueller Stand:**
- ✅ SiCE schlägt Arasan (non-NNUE) klar
- ❌ SiCE verliert gegen Stockfish komplett
- 🎯 **Hauptproblem: Suchtiefe (SiCE: 14.4 vs Stockfish: 23.3)**
- 💡 **Lösung: Move Ordering + Pruning + Incremental Eval**

**Erwartetes Ergebnis:**
- Bei gleicher Suchtiefe wie Stockfish: **+200-400 Elo**
- Mit allen Optimierungen: **2500+ Elo Ziel erreichbar**

**Priorität:** Move Ordering und Pruning zuerst, dann Incremental Evaluation

---

*Erstellt: 20. Dezember 2026*  
*Basierend auf Tournament Tests für Linear Issues ME-91 und ME-92*
*SiCE Version: 0.3.16*  
*Build: ARM macOS (Apple Silicon)*
