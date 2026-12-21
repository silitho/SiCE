# Tournament Configuration Files

## Übersicht

Dieses Verzeichnis enthält die Konfigurationsdateien für die Tournament-Manager **Fastchess** und **Banksia**. 

**WICHTIG:**
- Vor jedem Tournament wird automatisch der neueste SiCE Build kopiert
- Alle Konfigurationen und Skripte verwenden IMMER alle 3 Engines (SiCE, Stockfish, Arasan)
- Move Ordering, Pruning und Quiescence sind bereits optimal in SiCE 0.3.21 umgesetzt (ME-45)

---

## Wichtige Erkenntnisse

### ✅ Bereits umgesetzt (SiCE 0.3.21)
- **Move Ordering:** TT-Move, MVV-LVA, Killer Moves, History Heuristic, Counter Moves
- **Pruning:** Null Move Pruning mit Verifikation, Late Move Reductions, Futility Pruning
- **Quiescence Search:** Alle Captures, Check Extensions, Stand Pat Detection, SEE
- **Parameter:** Per SPSA (ME-45) optimal abgestimmt

### 🎯 Aktuelles Hauptproblem
**Incremental Evaluation fehlt** → SiCE berechnet Evaluation von Grund auf neu bei jedem Knoten
- **Auswirkung:** Suchtiefe-Lücke von 8.9 Halbzügen zu Stockfish
- **Lösung:** Incremental Evaluation implementieren → +2-4 Halbzüge → +50-150 Elo

---

## Konfigurationsdateien

### Banksia Konfigurationen (`config/banksia/`)

Alle Banksia-Konfigurationen verwenden **alle 3 Engines**:

| Datei | Beschreibung | Engines |
|-------|-------------|---------|
| `sice_vs_stockfish.json` | Round-Robin Tournament | SiCE, Stockfish, Arasan |
| `sice_vs_arasan.json` | Round-Robin Tournament | SiCE, Stockfish, Arasan |
| `sice_vs_all.json` | Round-Robin Tournament | SiCE, Stockfish, Arasan |

**Wichtige Parameter:**
- `"players"`: Enthält **alle 3 Engines**
- `"time control.mode"`: `"movetime"`
- `"time control.time"`: `0.01` (0.01 Sekunden pro Zug)
- `"openings.books[2].type"`: `"epd"` (EPD-Format funktioniert)

### Fastchess Konfigurationen (`config/fastchess/`)

| Datei | Beschreibung | Status |
|-------|-------------|--------|
| `sice_vs_stockfish.json` | Dokumentation für alle 3 Engines | ⚠️ JSON nicht direkt ladbar |
| `sice_vs_arasan.json` | Dokumentation für alle 3 Engines | ⚠️ JSON nicht direkt ladbar |
| `sice_vs_all.json` | Dokumentation für alle 3 Engines | ⚠️ JSON nicht direkt ladbar |

**Hinweis:** Die Fastchess-JSON-Dateien dienen als **Dokumentation** der Parameter für alle 3 Engines.

---

## Ausführbare Skripte

### Haupt-Skripte (`tools/`)
- **`run_banksia_all.sh`** - Banksia Tournament mit allen 3 Engines
- **`run_fastchess_all.sh`** - Fastchess Tournament mit allen 3 Engines

**Verwendung:**
```bash
cd tests/tournaments
./tools/run_banksia_all.sh
./tools/run_fastchess_all.sh
```

**Funktionen:**
1. Kopieren automatisch den neuesten SiCE Build
2. Prüfen die SiCE Version
3. Prüfen, dass alle 3 Engines vorhanden sind
4. Führen Tournament mit allen 3 Engines durch

---

## Wichtige Pfade

- **Engines:**
  - `./engines/sice/sice` (wird vor jedem Tournament aktualisiert)
  - `./engines/stockfish/stockfish`
  - `./engines/arasan/arasan`
- **Syzygy-TB:** `/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6`
- **Eröffnungsbücher:** `./openings/fastchess.epd`
- **Ergebnisse:**
  - Banksia: `./results/banksia/all_3_engines/`
  - Fastchess: `./results/fastchess/all_3_engines/`

---

## Engine-spezifische Optionen

### SiCE 0.3.21
- `SyzygyPath` = `"/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"`
- `Hash` = `256`
- `Threads` = `1`
- **Move Ordering:** ✅ Optimal (ME-45)
- **Pruning:** ✅ Optimal (ME-45)
- **Quiescence:** ✅ Optimal (ME-45)
- **Evaluation:** ❌ Full Evaluation (nicht incremental)

### Stockfish 19
- `SyzygyPath` = `"/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"`
- `Hash` = `256`
- `Threads` = `1`
- **Incremental Evaluation:** ✅

### Arasan v24.2.2
- `SyzygyTbPath` = `"/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"` (⚠️ ACHTUNG: anderer Name!)
- `Hash` = `256`
- `Threads` = `1`
- `Use NNUE` = `false` (non-NNUE Modus)

---

## Letzte Aktualisierung

- **Datum:** 20. Dezember 2026
- **SiCE Version:** 0.3.21
- **Getestete Versionen:**
  - Banksia: v4.0.2
  - Fastchess: v4.0.2
  - SiCE: 0.3.21
  - Stockfish: 19
  - Arasan: v24.2.2

---

## WICHTIGSTE REGELN

> **🔴 Vor jedem Tournament:**
> ```bash
> cp /Users/michael_erdmann/Projekte/SiCE/build/sice ./engines/sice/sice
> chmod +x ./engines/sice/sice
> ```

> **🟡 Nach jedem Tournament:**
> ```bash
> # Optimierungsbericht aktualisieren
> nano OPTIMIZATION_REPORT.md
> ```

> **🟢 Immer alle 3 Engines verwenden:**
> - SiCE (neueste Version)
> - Stockfish 19
> - Arasan v24.2.2 (non-NNUE)
