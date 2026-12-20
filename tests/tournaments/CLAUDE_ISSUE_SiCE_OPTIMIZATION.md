# [P1] SiCE Suchtiefe optimieren - Hauptursache für Elo-Verlust gegen Stockfish

**Projekt:** SiCE
**Typ:** Performance-Optimierung
**Priorität:** P1 (Kritisch)
**Status:** In Linear als ME-124 erstellt
**Linear Issue:** [ME-124](https://linear.app/merdmann/issue/ME-124/p1-sice-suchtiefe-optimieren-hauptursache-fuer-elo-verlust-gegen)
**Verwandte Issues:** ME-91, ME-92
**SiCE Version:** 0.3.16
**Testumgebung:** macOS ARM (Apple Silicon)

---

## 🎯 Zusammenfassung

**SiCE verliert gegen Stockfish mit 0-10 (Elo: -600), obwohl es einen höheren NPS hat (1.84M vs 1.38M).**

**Hauptproblem:** Suchtiefe-Lücke von **8.9 Halbzügen** (SiCE: 14.4 vs Stockfish: 23.3).

**Paradox:** SiCE ist schneller (höherer NPS), erreicht aber weniger Tiefe → **Algorithmus-Ineffizienz**.

---

## 📊 Testergebnisse

### SiCE 0.3.16 vs Stockfish 19 (10 Partien, 40/1.0+0.1)

| Metrik | SiCE 0.3.16 | Stockfish 19 | Δ |
|--------|-------------|--------------|---|
| **Ergebnis** | 0-10 | 10-0 | -10 |
| **Elo-Differenz** | -600 | +600 | **-1200** |
| **Suchtiefe/Zug** | 14.4 | **23.3** | **-8.9** ⭐ |
| **NPS** | **1,838,406** | 1,379,756 | **+458,650** |
| **Knoten/Zug** | 203K | 166K | +37K |
| **Zeit/Zug** | 0.110s | 0.120s | -0.010s |

### SiCE 0.3.16 vs Arasan v24.2.2 (non-NNUE) (10 Partien)

| Metrik | SiCE 0.3.16 | Arasan | Δ |
|--------|-------------|--------|---|
| **Ergebnis** | 6-2-2 | 2-2-6 | +4 |
| **Elo-Differenz** | +126 | -126 | **+252** |
| **Suchtiefe/Zug** | **15.0** | 15.2 | -0.2 |
| **NPS** | **1,708,912** | 792,616 | **+916,296** |

**→ Fazit: Bei ähnlicher Suchtiefe gewinnt SiCE klar. Bei tieferer Suche verliert SiCE komplett.**

---

## 🔍 Root Cause Analysis

### 1. **Move Ordering (Hauptverdacht)**
- SiCE hat höheren NPS, erreicht aber weniger Tiefe → **falsche Zugreihenfolge**
- Schlechte Move Ordering führt zu vielen "bad cuts" und ineffizienter Suche
- Verdacht: TT-Move, Captures (MVV-LVA), Killer Moves, History Heuristic nicht optimal

### 2. **Pruning zu aggressiv**
- Null Move Pruning (NMP) schneidet möglicherweise zu viele gute Züge ab
- Late Move Reductions (LMR) Reduktionsfaktoren zu hoch
- Futility Pruning Schwellenwerte zu niedrig

### 3. **Evaluation-Funktion langsam**
- Hoher NPS deutet auf schnelle Move Generation hin
- Evaluation wird möglicherweise von Grund auf neu berechnet (keine Incremental Evaluation)
- 100+ UCI-Optionen deuten auf komplexe Evaluation hin

### 4. **Quiescence Search**
- Wird Q-Search korrekt implementiert?
- Werden alle Captures einbezogen?
- Check Extensions: Werden Schachgebote korrekt verlängert?

---

## 🎯 Optimierungsziele

### ⭐⭐⭐⭐⭐ **P1: Suchtiefe erhöhen (Ziel: 20-24 Halbzüge)**

#### 1. Move Ordering optimieren
**Aufwand:** Mittel | **Elo-Gewinn:** +50-150

- [ ] **TT-Move immer zuerst** ✓ (bereits implementiert)
- [ ] **Captures nach MVV-LVA sortieren**
  ```cpp
  // MVV-LVA: Most Valuable Victim - Least Valuable Attacker
  int mvv_lva_score = piece_value[victim] * 10 - piece_value[attacker];
  ```
- [ ] **Killer Moves (2 pro Tiefe)** mit hoher Priorität
- [ ] **History Heuristic verbessern** (Bonuse/Malus für Cutoffs)

#### 2. Pruning kalibrieren
**Aufwand:** Mittel | **Elo-Gewinn:** +50-100

- [ ] **Null Move Pruning mit Verifikation** (wie Stockfish 11)
  ```cpp
  if (depth >= nmp_min_depth && !in_check && !is_pv) {
      score = -search(pos, depth - R - 1, ...);
      if (score >= beta) return beta;
      // Verifikation ab Resttiefe nmp_verification_depth
      if (depth >= nmp_verification_depth) {
          score = search(pos, depth - R, ...);
      }
  }
  ```
- [ ] **LMR-Tabelle testen** (verschiedene Reduktionsfaktoren)
- [ ] **Futility Pruning dynamisch** (basierend auf Material)

#### 3. Quiescence Search verbessern
**Aufwand:** Niedrig | **Elo-Gewinn:** +20-50

- [ ] **Alle Captures in Q-Search einbeziehen**
- [ ] **Check Extensions immer anwenden**
- [ ] **Stand Pat Detection**
- [ ] **SEE für alle Captures**

### ⭐⭐⭐ **P2: Evaluation beschleunigen**

#### 4. Incremental Evaluation implementieren
**Aufwand:** Hoch | **Elo-Gewinn:** +50-150

**Aktuell:** Vollständige Evaluation bei jedem Zug (langsam)
**Ziel:** Nur geänderte Teile neu bewerten (schnell)

```cpp
// Statt: eval = evaluate(position);
// Besser: eval = update_evaluation(prev_eval, position, move);

int update_evaluation(int prev_eval, const Position& pos, Move move) {
    int delta = 0;
    delta += pst_delta(move.from(), move.to());
    delta += mobility_delta(pos, move);
    delta += material_delta(pos, move);
    // ... andere Terme
    return prev_eval + delta;
}
```

---

## 📊 Erwarteter Impact

| Optimierung | Suchtiefe | Elo-Gewinn | Aufwand | Priorität |
|-------------|-----------|------------|---------|-----------|
| Move Ordering | +2-4 | +50-150 | Mittel | P1 |
| Pruning Kalibrierung | +2-3 | +50-100 | Mittel | P1 |
| Better Q-Search | +1-2 | +20-50 | Niedrig | P1 |
| Incremental Eval | +2-4 | +50-150 | Hoch | P2 |
| Syzygy DTZ | +0.5-1 | +10-30 | Niedrig | P2 |

**Gesamtpotenzial: +200-400 Elo bei voller Suchtiefe!**

---

## 🔧 Konkrete Implementation

### 1. Profiling (Dringend!)

**Ziel:** Hotspots identifizieren, Bottlenecks finden

```bash
# macOS
perf record -g ./sice bench
perf report

# Linux
perf stat -e cycles,instructions,cache-misses ./sice bench
```

**Erwartet:** Zeit in `evaluate()` vs `search()` messen

### 2. Move Ordering testen

**Testplan:**
1. Aktuelle Move Ordering loggen
2. TT-Move Hit-Rate messen
3. Killer Move Effektivität prüfen
4. History Heuristic testen

### 3. Pruning Parameter experimentieren

**Testmatrix:**
| LMR | NMP | Futility | Suchtiefe | Elo |
|-----|-----|----------|-----------|-----|
| Standard | Standard | Standard | Baseline | - |
| Aggressiv | Standard | Standard | ? | ? |
| Standard | Mit Verifikation | Standard | ? | ? |
| Standard | Standard | Dynamisch | ? | ? |

### 4. Incremental Evaluation

**Schritte:**
1. Aktuelle Evaluation analysieren
2. Delta-Updates für jede Komponente implementieren:
   - Material
   - PST (Piece-Square Tables)
   - Mobility
   - King Safety
   - Pawn Structure
3. Performance messen

---

## 📁 Referenzen

### Tournament-Ergebnisse
- **SiCE vs Arasan:** `tests/tournaments/results/banksia/sice_vs_arasan/`
  - `games.pgn` - Alle 10 Partien
  - `results.txt` - Zusammenfassung
  - `logs/` - Engine-Logs

- **SiCE vs Stockfish:** `tests/tournaments/results/banksia/sice_vs_stockfish/`
  - `games.pgn` - Alle 10 Partien
  - `results.txt` - Zusammenfassung
  - `logs/` - Engine-Logs

### Konfigurationen
- `tests/tournaments/config/banksia/sice_vs_arasan.json`
- `tests/tournaments/config/banksia/sice_vs_stockfish.json`

### Engines
- `tests/tournaments/engines/sice/sice` (SiCE 0.3.16)
- `tests/tournaments/engines/stockfish/stockfish` (Stockfish 19)
- `tests/tournaments/engines/arasan/arasan` (Arasan 24.2.2, non-NNUE)

### Dokumente
- `tests/tournaments/OPTIMIZATION_REPORT_M91_M92.md` - Detaillierte Analyse
- `docs/SPEC.md` - Spezifikation (NFR-05, NFR-10)
- `docs/COMPETITORS.md` - Wettbewerbs-Engines

---

## ✅ Akzeptanzkriterien

- [ ] Suchtiefe von 14.4 auf mindestens **20 Halbzüge** erhöhen
- [ ] Elo gegen Stockfish von -600 auf **-200 oder besser** verbessern
- [ ] Elo gegen Arasan von +126 auf **+150 oder besser** verbessern
- [ ] Performance-Verlust vermeiden (NPS sollte nicht unter 1.5M fallen)

---

## 📞 Zusammenfassung

**Problem:** SiCE verliert gegen Stockfish 0-10, obwohl es schneller ist (höherer NPS).

**Ursache:** Suchtiefe-Lücke von 8.9 Halbzügen (SiCE: 14.4 vs Stockfish: 23.3).

**Lösung:** Move Ordering + Pruning + Incremental Evaluation.

**Ziel:** +200-400 Elo durch Suchtiefe-Optimierung.

**Priorität:** P1 - Kritisch für 2500+ Elo Ziel.

---

**Erstellt:** 20. Dezember 2026  
**Basierend auf:** Tournament Tests ME-91, ME-92  
**SiCE Version:** 0.3.16  
**Testumgebung:** macOS ARM (Apple Silicon)
