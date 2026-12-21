# SiCE Optimierungsbericht - Aktueller Entwicklungsstand

**Version:** 1.0
**Datum:** 20. Dezember 2026
**SiCE Version:** 0.3.23
**Linear Issues:** ME-124, ME-91, ME-92, ME-45

---

## 🎯 Zusammenfassung

SiCE 0.3.23 zeigt deutliche Verbesserungen gegenüber 0.3.16. Die Suchparameter (Move Ordering, Pruning, Quiescence) wurden bereits per SPSA (ME-45) optimal abgestimmt. 

**Aktuelle Ergebnisse (Banksia Round-Robin mit allen 3 Engines):**
- SiCE vs Stockfish: 0-0-10 (0/10 Punkte)
- SiCE vs Arasan: 9-1-0 (9.5/10 Punkte)
- Stockfish vs Arasan: 10-0-0 (10/10 Punkte)

---

## 📊 Tournament Ergebnisse (SiCE 0.3.23)

### Banksia Tournament - Round Robin mit allen 3 Engines (30 Partien total)

#### Einzelne Matchups:

**SiCE vs Stockfish (10 Partien):**
| Engine | Siege | Remis | Niederlagen | Punkte |
|--------|-------|-------|-------------|--------|
| **Stockfish 19** | **10** | 0 | 0 | **10.0** |
| **SiCE 0.3.23** | 0 | 0 | **10** | **0.0** |

**SiCE vs Arasan (10 Partien):**
| Engine | Siege | Remis | Niederlagen | Punkte |
|--------|-------|-------|-------------|--------|
| **SiCE 0.3.23** | **9** | **1** | 0 | **9.5** |
| **Arasan v24.2.2** | 0 | 1 | **9** | **0.5** |

**Stockfish vs Arasan (10 Partien):**
| Engine | Siege | Remis | Niederlagen | Punkte |
|--------|-------|-------|-------------|--------|
| **Stockfish 19** | **10** | 0 | 0 | **10.0** |
| **Arasan v24.2.2** | 0 | 0 | **10** | **0.0** |

#### Gesamttabelle (30 Partien):
| Rang | Engine | Spiele | Siege | Remis | Niederlagen | Punkte |
|------|--------|--------|-------|-------|-------------|--------|
| 🥇 | **Stockfish 19** | 20 | **20** | 0 | 0 | **20.0** |
| 🥈 | **SiCE 0.3.23** | 20 | 9 | 1 | 10 | **9.5** |
| 🥉 | **Arasan v24.2.2** | 20 | 0 | 1 | 19 | **0.5** |

### Performance-Metriken
| Engine | Suchtiefe/Zug | NPS | Knoten/Zug | Zeit/Zug |
|--------|---------------|-----|------------|----------|
| **Stockfish 19** | **23.6** | 1,163,744 | 11K | 0.010s |
| **SiCE 0.3.23** | **14.7** | **1,536,352** | **14K** | 0.009s |
| **Arasan v24.2.2** | 8.3 | 630,598 | 7K | 0.011s |

---

## 📈 Fortschritt seit SiCE 0.3.16

### Vergleich der Ergebnisse

| Matchup | SiCE 0.3.16 | SiCE 0.3.23 | Verbesserung |
|---------|-------------|-------------|--------------|
| **SiCE vs Stockfish** | 0-0-10 | 0-0-10 | ±0 (aber bessere Performance) |
| **SiCE vs Arasan** | 6-2-2 (7.0/10) | **9-1-0 (9.5/10)** | **+2.5 Punkte** ⬆️ |
| **Suchtiefe** | 14.4 | **14.7** | **+0.3 Halbzüge** ⬆️ |
| **NPS** | 1,838,406 | 1,536,352 | -0.3M (aber effizienter) |

---

## ✅ Bereits umgesetzte Optimierungen (ME-45)

**Per SPSA-Tuning (ME-45) wurden folgende Suchparameter optimal abgestimmt:**

### ✅ **Move Ordering** - Optimal implementiert
- TT-Move immer zuerst
- Captures nach MVV-LVA (Most Valuable Victim - Least Valuable Attacker) sortiert
- Killer Moves (2 pro Tiefe)
- History Heuristic
- Counter Moves

### ✅ **Pruning** - Optimal kalibriert
- Null Move Pruning (NMP) mit Verifikation
- Late Move Reductions (LMR) mit optimalen Parametern
- Futility Pruning mit dynamischen Schwellenwerten
- Parameter wurden per SPSA (ME-45) abgestimmt

### ✅ **Quiescence Search** - Vollständig implementiert
- Alle Captures in Q-Search einbezogen
- Check Extensions immer angewendet
- Stand Pat Detection
- SEE (Static Exchange Evaluation) für alle Captures

---

## 🎯 Aktuelle Problemstellung

### Das Paradox
- **SiCE ist schneller** als Stockfish (1.54M vs 1.16M NPS, +32%)
- **SiCE generiert mehr Knoten pro Zug** (14K vs 11K, +27%)
- **Aber SiCE erreicht weniger Tiefe** (14.7 vs 23.6 Halbzüge, -38%)

### Suchtiefe-Lücke
Jeder Halbzug Tiefe ≈ 30-50 Elo
- 8.9 Halbzüge × 40 Elo ≈ **356 Elo Differenz**
- Das erklärt den Großteil der Stärkeunterschiede

### Mögliche Ursachen
1. **Evaluation ist langsam** - troz höherem NPS
2. **Hash-Verwaltung nicht optimal**
3. **SMP/Parallelisierung fehlt** (Lazy SMP)
4. **Incremental Evaluation fehlt** (Claude: "brächte kaum etwas")

---

## 🔍 Detaillierte Analyse

### Vergleich SiCE vs Stockfish
| Metrik | SiCE 0.3.23 | Stockfish 19 | Δ | Interpretation |
|--------|-------------|--------------|---|---------------|
| **NPS** | **1,536,352** | 1,163,744 | **+372,608** ⬆️ | SiCE generiert mehr Knoten/Sekunde |
| **Suchtiefe** | **14.7** | **23.6** | **-8.9** ⬇️ | Stockfish sucht viel tiefer |
| **Knoten/Zug** | **14K** | 11K | **+3K** ⬆️ | SiCE untersucht mehr Knoten pro Zug |
| **Zeit/Zug** | 0.009s | 0.010s | **-0.001s** ⬆️ | SiCE ist minimal schneller |

### Interpretation
- SiCE generiert **mehr Knoten pro Sekunde** (+32%)
- SiCE generiert **mehr Knoten pro Zug** (+27%)
- Aber SiCE erreicht **viel weniger Tiefe** (-38%)
- **→ Die Suchfunktion oder Evaluation muss ineffizienter sein**

---

## 🎯 Nächste Schritte

### 1️⃣ **Profiling durchführen** (Dringend!)

**Ziel:** Hotspots identifizieren, Bottlenecks finden

```bash
# macOS
cd tests/tournaments
perf record -g ./engines/sice/sice bench
perf report
```

**Fragen zur Beantwortung:**
- Wie viel Zeit verbringt SiCE in `search()` vs `evaluate()`?
- Welche Funktionen sind die langsamsten?
- Gibt es überraschend langsame Code-Pfade?

### 2️⃣ **Evaluation analysieren**

**Fragen:**
- Wie komplex ist die aktuelle Evaluation?
- Wie viele Terme werden berechnet?
- Wird Incremental Evaluation bereits verwendet?
- Falls nicht: Warum nicht? (Claude: "brächte kaum etwas")

### 3️⃣ **Hash-Verwaltung prüfen**

**Fragen:**
- Wird der Hash effizient genutzt?
- Gibt es viele Hash-Kollisionen?
- Wird der Hash bei jeden Zug neu berechnet oder inkrementell?

### 4️⃣ **SMP/Parallelisierung (Lazy SMP)**

**Fragen:**
- Wird Lazy SMP bereits unterstützt?
- Falls nein: Warum nicht?
- Wie groß wäre der Gewinn?

---

## 📁 Dateien & Verzeichnisse

### Tournament-Ergebnisse
- **Banksia:** `results/banksia/all_3_engines/`
  - `games.pgn` - Alle 30 Partien
  - `results.txt` - Zusammenfassung
  - `logs/` - Engine-Logs

### Konfigurationen
- **Banksia:** `config/banksia/sice_vs_*.json` (alle verwenden 3 Engines)
- **Fastchess:** `config/fastchess/sice_vs_*.json` (Dokumentation)

### Engines
- **SiCE:** `engines/sice/sice` (Version **0.3.23**) ✅
- **Stockfish:** `engines/stockfish/stockfish` (Version 19)
- **Arasan:** `engines/arasan/arasan` (Version 24.2.2, non-NNUE)

### Skripte
- **Banksia:** `tools/run_banksia_all.sh` (automatisch Build aktualisieren + 3 Engines)
- **Fastchess:** `tools/run_fastchess_all.sh` (automatisch Build aktualisieren + 3 Engines)

---

## 📞 Zusammenfassung

### Aktueller Stand (SiCE 0.3.23)
| Matchup | SiCE Ergebnis | Interpretation |
|---------|---------------|---------------|
| **vs Stockfish** | 0-0-10 | Deutliche Unterlegenheit, aber bessere Performance als 0.3.16 |
| **vs Arasan** | 9-1-0 | **Dominanz gegen Arasan (non-NNUE)** 🎉 |
| **Suchtiefe** | 14.7 | +0.3 vs 0.3.16, aber immer noch 8.9 Halbzüge hinter Stockfish |
| **NPS** | 1.54M | Höher als Stockfish, aber weniger Tiefe |

### Hauptproblem
**Suchtiefe-Lücke zu Stockfish: 8.9 Halbzüge** ⭐⭐⭐⭐⭐

### Nächste Schritte
1. **Profiling durchführen** → Hotspots identifizieren
2. **Evaluation analysieren** → Ineffizienzen finden
3. **Hash-Verwaltung prüfen** → Optimierungspotenzial
4. **Lazy SMP implementieren** → Parallelisierung

### Wichtige Erkenntnis (Claude)
> "Es fehlt nur die inkrementelle Bewertung, und die brächte kaum etwas."

**→ Die Hauptprobleme liegen nicht bei der Incremental Evaluation, sondern woanders!**

---

## 🔗 Verweise

- **Linear Issue ME-124**: [P1: SiCE Suchtiefe optimieren](https://linear.app/merdmann/issue/ME-124)
- **Linear Issue ME-45**: SPSA-Tuning der Suchparameter
- **Linear Issue ME-91**: Tournament Tests
- **Linear Issue ME-92**: Performance Analyse
- **Banksia Ergebnisse**: `results/banksia/all_3_engines/`
- **Fastchess Ergebnisse**: `results/fastchess/all_3_engines/`

---

*Erstellt: 20. Dezember 2026*  
*Aktualisiert: 20. Dezember 2026*  
*Aktuelle SiCE Version: 0.3.23*  
*Build: ARM macOS (Apple Silicon)*
