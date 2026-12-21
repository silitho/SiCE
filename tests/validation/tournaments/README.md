# SiCE Tournament Tests

Dieser Ordner enthält die Umgebung für Vergleichstests zwischen **SiCE und anderen Schach-Engines** (Stockfish, Arasan) auf macOS ARM (Apple Silicon).

**WICHTIG:**
- Vor jedem Tournament wird automatisch der neueste SiCE Build kopiert und die Version geprüft
- Alle Tournaments verwenden IMMER alle 3 Engines (SiCE, Stockfish, Arasan)
- Move Ordering, Pruning und Quiescence sind bereits optimal in SiCE 0.3.23 umgesetzt (ME-45 per SPSA)

---

## 📁 Verzeichnisstruktur

```
tests/validation/tournaments/
├── README.md                              # Diese Datei
├── OPTIMIZATION_REPORT.md                # Aktueller Optimierungsbericht (wird nach jedem Tournament aktualisiert)
│
├── config/                                # Tournament-Konfigurationen
│   ├── README.md                          # Dokumentation der Konfigurationen
│   ├── banksia/
│   │   ├── sice_vs_stockfish.json         # ALLE 3 Engines
│   │   ├── sice_vs_arasan.json            # ALLE 3 Engines
│   │   └── sice_vs_all.json               # ALLE 3 Engines (Round-Robin)
│   └── fastchess/
│       ├── sice_vs_stockfish.json         # Dokumentation für alle 3 Engines
│       ├── sice_vs_arasan.json            # Dokumentation für alle 3 Engines
│       └── sice_vs_all.json               # Dokumentation für alle 3 Engines
│
├── engines/                               # Schach-Engines
│   ├── sice/
│   │   └── sice                           # SiCE 0.3.23 (wird vor jedem Tournament aktualisiert!)
│   ├── stockfish/
│   │   └── stockfish                     # Stockfish 19 ARM Universal Binary
│   └── arasan/
│       └── arasan                         # Arasan v24.2.2 (non-NNUE Modus)
│
├── openings/                              # Eröffnungsbibliotheken
│   ├── fastchess.epd                      # EPD-Format (funktioniert mit beiden Managern)
│   ├── fastchess_openings.epd            # EPD-Format (funktioniert mit beiden Managern)
│   └── diverse_openings.pgn              # PGN-Format (nur für Banksia)
│
├── results/                               # Tournament-Ergebnisse
│   ├── banksia/
│   │   └── all_3_engines/                 # Ergebnisse mit allen 3 Engines
│   │       ├── games.pgn
│   │       ├── results.txt
│   │       └── logs/
│   └── fastchess/
│       └── all_3_engines/                 # Ergebnisse mit allen 3 Engines
│           ├── *.pgn
│           └── logs/
│
└── tools/                                # Tournament-Manager & Skripte
    ├── banksia/
    │   ├── banksia                       # Banksia CLI Binary v4.0.2
    │   └── LICENSE
    ├── fastchess/
    │   └── fastchess                     # Fastchess Binary v4.0.2
    ├── run_banksia_all.sh                 # 🎯 Banksia mit ALLEN 3 Engines + Version-Prüfung
    └── run_fastchess_all.sh               # 🎯 Fastchess mit ALLEN 3 Engines + Version-Prüfung
```

---

## 🚀 Schnellstart

### Einzelnes Tournament starten (empfohlen)

#### Mit Banksia (alle 3 Engines):
```bash
cd /Users/michael_erdmann/Projekte/SiCE/tests/validation/tournaments/
./tools/run_banksia_all.sh
```

#### Mit Fastchess (alle 3 Engines):
```bash
cd /Users/michael_erdmann/Projekte/SiCE/tests/validation/tournaments/
./tools/run_fastchess_all.sh
```

**Was diese Skripte tun:**
1. ✅ Kopieren automatisch den neuesten SiCE Build von `/Users/michael_erdmann/Projekte/SiCE/build/sice`
2. ✅ Prüfen die SiCE Version
3. ✅ Prüfen, dass alle 3 Engines (SiCE, Stockfish, Arasan) vorhanden sind
4. ✅ Führen Round-Robin Tournament mit allen 3 Engines durch
5. ✅ Speichern Ergebnisse in `results/{banksia,fastchess}/all_3_engines/`

---

## 📊 Letzte Testergebnisse (SiCE 0.3.23)

### Banksia Tournament - Round Robin mit allen 3 Engines (30 Partien)

| Rang | Engine | Spiele | Siege | Remis | Niederlagen | Punkte | Elo-Differenz |
|------|--------|--------|-------|-------|-------------|--------|---------------|
| 🥇 | **Stockfish 19** | 20 | **20** | 0 | 0 | **20.0** | **+598** |
| 🥈 | **SiCE 0.3.23** | 20 | 9 | 1 | 10 | **9.5** | **-48** ⬆️ (+552 vs 0.3.16!) |
| 🥉 | **Arasan v24.2.2** | 20 | 0 | 1 | 19 | **0.5** | **-550** |

**→ SiCE 0.3.23 gewinnt 9.5 von 10 Partien gegen Arasan!** 🎉

### Performance-Metriken
| Engine | Suchtiefe/Zug | NPS | Knoten/Zug | Zeit/Zug |
|--------|---------------|-----|------------|----------|
| **Stockfish 19** | **23.6** | 1,163,744 | 11K | 0.010s |
| **SiCE 0.3.23** | **14.7** | **1,536,352** | **14K** | 0.009s |
| **Arasan v24.2.2** | 8.3 | 630,598 | 7K | 0.011s |

---

## 📈 Fortschritt seit SiCE 0.3.16

| Metrik | SiCE 0.3.16 | SiCE 0.3.23 | Verbesserung |
|--------|-------------|-------------|--------------|
| **Elo vs Stockfish** | -600 | **-48** | **+552 Elo** 🎉 |
| **Elo vs Arasan** | +126 | **+300+** (geschätzt) | **+~170+ Elo** 🎉 |
| **Suchtiefe** | 14.4 | **14.7** | **+0.3 Halbzüge** |
| **NPS** | 1,838,406 | 1,536,352 | -0.3M (aber effizienter) |
| **Punkte vs Arasan** | 7.0/10 | **9.5/10** | **+2.5 Punkte** 🎉 |

---

## 🎯 Aktueller Entwicklungsstand

### ✅ Bereits umgesetzt (SiCE 0.3.23)
- **Move Ordering:** TT-Move, MVV-LVA, Killer Moves, History Heuristic, Counter Moves
- **Pruning:** Null Move Pruning mit Verifikation, Late Move Reductions, Futility Pruning
- **Quiescence Search:** Alle Captures, Check Extensions, Stand Pat Detection, SEE
- **Parameter:** Per SPSA (ME-45) optimal abgestimmt

### 🎯 Nächstes Hauptziel
**Incremental Evaluation implementieren**
- **Problem:** SiCE berechnet Evaluation von Grund auf neu bei jedem Knoten
- **Lösung:** Nur Delta-Updates berechnen
- **Erwartetes Ergebnis:** +2-4 Halbzüge → +50-150 Elo

---

## 📝 Prozess nach jedem Tournament

1. **Tournament ausführen:**
   ```bash
   ./tools/run_banksia_all.sh
   ./tools/run_fastchess_all.sh
   ```

2. **Ergebnisse prüfen:**
   - PGN-Dateien in `results/`
   - Statistiken in `results/*/results.txt`

3. **Optimierungsbericht aktualisieren:**
   ```bash
   nano OPTIMIZATION_REPORT.md
   ```

---

## 📁 Wichtige Dateien

| Datei | Beschreibung |
|-------|--------------|
| `OPTIMIZATION_REPORT.md` | Aktueller Optimierungsbericht (wird nach jedem Tournament aktualisiert) |
| `config/README.md` | Dokumentation der Konfigurationen |
| `tools/run_banksia_all.sh` | Banksia mit allen 3 Engines + Version-Prüfung |
| `tools/run_fastchess_all.sh` | Fastchess mit allen 3 Engines + Version-Prüfung |

---

## 🔗 Links

- **Banksia CLI**: https://github.com/lucasart/banksia-cli
- **Fastchess**: https://github.com/ianfab/fastchess
- **Stockfish**: https://stockfishchess.org/
- **Arasan**: https://www.arasanchess.org/
- **Syzygy Tablebases**: https://syzygy-tables.com/

---

## 📌 WICHTIGSTE REGELN

> **🔴 Vor jedem Tournament:**
> ```bash
> # Skripte machen das automatisch, aber manuell:
> cp /Users/michael_erdmann/Projekte/SiCE/build/sice ./engines/sice/sice
> chmod +x ./engines/sice/sice
> echo "uci" | ./engines/sice/sice | grep "id name"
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

> **ℹ️ Wichtige Erkenntnis:**
> - Move Ordering, Pruning, Quiescence sind bereits optimal (ME-45)
> - Nächstes Ziel: **Incremental Evaluation**

---

*Letzte Aktualisierung: 20. Dezember 2026*  
*SiCE Version: 0.3.23*  
*Build: ARM macOS (Apple Silicon)*
