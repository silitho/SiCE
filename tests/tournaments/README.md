# SiCE Tournament Tests

Dieser Ordner enthält die Umgebung für Vergleichstests zwischen **SiCE und anderen Schach-Engines** (Stockfish, Arasan) auf macOS ARM (Apple Silicon).

## 📁 Verzeichnisstruktur

```
tests/tournaments/
├── README.md                              # Diese Datei
├── OPTIMIZATION_REPORT_M91_M92.md         # Optimierungsauftrag für Claude
│
├── config/                                # Tournament-Konfigurationen
│   ├── README.md                          # Dokumentation der Konfigurationen
│   ├── banksia/
│   │   ├── sice_vs_stockfish.json         # SiCE vs Stockfish (10 Partien)
│   │   ├── sice_vs_arasan.json            # SiCE vs Arasan (10 Partien)
│   │   └── sice_vs_all.json               # Rundenturnier: SiCE vs Stockfish vs Arasan
│   └── fastchess/
│       ├── sice_vs_stockfish.json
│       ├── sice_vs_arasan.json
│       └── sice_vs_all.json
│
├── engines/                               # Schach-Engines
│   ├── sice/
│   │   └── sice                           # Aktueller SiCE Build
│   ├── stockfish/
│   │   └── stockfish                     # Stockfish 19 ARM Universal Binary
│   └── arasan/
│       └── arasan                         # Arasan v24.2.2 (non-NNUE Modus)
│
├── openings/                              # Eröffnungsbibliotheken
│   └── diverse_openings.pgn              # Verschiedene Eröffnungen
│
├── results/                               # Tournament-Ergebnisse
│   ├── banksia/
│   │   ├── sice_vs_stockfish/
│   │   │   ├── games.pgn
│   │   │   ├── results.txt
│   │   │   └── logs/
│   │   ├── sice_vs_arasan/
│   │   │   ├── games.pgn
│   │   │   ├── results.txt
│   │   │   └── logs/
│   │   └── sice_vs_all/
│   │       ├── games.pgn
│   │       ├── results.txt
│   │       └── logs/
│   │           ├── 01_Arasan_vs_SiCE.txt
│   │           ├── 02_SiCE_vs_Arasan.txt
│   │           └── ...
│   └── fastchess/
│       ├── sice_vs_stockfish/
│       ├── sice_vs_arasan/
│       └── sice_vs_all/
│           ├── games.pgn
│           ├── results.txt
│           └── logs/
│
└── tools/                                # Tournament-Manager & Skripte
    ├── banksia/
    │   ├── banksia                       # Banksia CLI Binary
    │   └── LICENSE
    ├── fastchess/
    │   └── fastchess                     # Fastchess Binary
    ├── copy_sice.sh                      # Kopiert aktuellen SiCE Build
    ├── run_full_tournament.sh            # Startet volles Tournament (alle Engines)
    └── run_tournament.sh                 # Startet einzelnes Tournament
```

## 🚀 Schnellstart

### 1. Aktuellen SiCE Build kopieren

```bash
cd /Users/michael_erdmann/Projekte/SiCE/tests/tournaments/
./tools/copy_sice.sh
```

Dies kopiert automatisch den aktuellen SiCE Build aus:
- `/Users/michael_erdmann/Projekte/SiCE/build/sice`
- `/Users/michael_erdmann/Projekte/SiCE/build/Release/sice`
- `/Users/michael_erdmann/Projekte/SiCE/build/Debug/sice`
- `/Users/michael_erdmann/Projekte/SiCE/SiCE`

### 2. Einzelnes Tournament starten

#### Mit Banksia:

```bash
# SiCE vs Stockfish
./tools/banksia/banksia -t config/banksia/sice_vs_stockfish.json -yes

# SiCE vs Arasan (non-NNUE)
./tools/banksia/banksia -t config/banksia/sice_vs_arasan.json -yes

# Volles Rundenturnier (SiCE vs Stockfish vs Arasan)
./tools/banksia/banksia -t config/banksia/sice_vs_all.json -yes
```

#### Mit Fastchess:

```bash
# SiCE vs Stockfish
./tools/fastchess/fastchess -c config/fastchess/sice_vs_stockfish.json

# SiCE vs Arasan (non-NNUE)
./tools/fastchess/fastchess -c config/fastchess/sice_vs_arasan.json

# Volles Rundenturnier (SiCE vs Stockfish vs Arasan)
./tools/fastchess/fastchess -c config/fastchess/sice_vs_all.json
```

### 3. Vollständiges Tournament (alle Engines, beide Manager)

```bash
./tools/run_full_tournament.sh
```

## 📋 Tournament-Einstellungen

### Gemeinsame Parameter für beide Engines:

| Parameter | Wert | Beschreibung |
|-----------|------|--------------|
| **Hash** | 256 MB | Hash-Speicher für Suchbäume |
| **Threads** | 1 | 1 Thread pro Engine für fairen Vergleich |
| **SyzygyPath** | `/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6` | Tablebase-Pfade |
| **Use NNUE** (Arasan) | `false` | Non-NNUE Modus für fairen Vergleich |

### Tournament-Parameter:

| Parameter | Wert | Beschreibung |
|-----------|------|--------------|
| **Partien pro Paar** | 10 | 10 Partien (5x Weiß, 5x Schwarz) |
| **Bedenkzeit** | 1.0s + 0.1s | 1 Sekunde pro Zug + 0.1s Increment |
| **Concurrency** | 1 | 1 Spiel gleichzeitig |
| **Max. Züge** | 200 | Abbruch bei 200 Zügen |
| **Tabellenbasen** | 6 Stück | Syzygy 3-4-5-6 |

### Eröffnungsbuch:
- **Pfad**: `./openings/diverse_openings.pgn`
- **Modus**: Sequential (nacheinander durchgehen)

## 📊 Ausgabe & Statistiken

### Banksia-Ausgaben:
- **PGN-Dateien** (`results/banksia/*/games.pgn`) - Alle Partien
- **Ergebnisdatei** (`results/banksia/*/results.txt`) - Zusammenfassung
- **Engine-Logs** (`results/banksia/*/logs/`) - UCI-Kommunikation

### Fastchess-Ausgaben:
- **PGN-Dateien** (`results/fastchess/*/games.pgn`) - Alle Partien
- **Ergebnisdatei** (`results/fastchess/*/results.txt`) - Zusammenfassung
- **Engine-Logs** (`results/fastchess/*/logs/`) - Detaillierte Logs

## 🎯 Letzte Testergebnisse (SiCE 0.3.16)

### Banksia Tournament (10 Partien pro Paar)

| Engine | Spiele | Siege | Remis | Niederlagen | Punkte | Elo-Differenz |
|--------|--------|-------|-------|-------------|--------|---------------|
| **Stockfish 19** | 10 | **10** | 0 | 0 | **10.0** | **+600** |
| **SiCE 0.3.16** | 10 | 0 | 0 | 10 | **0.0** | **-600** |
| **Arasan v24.2.2** (non-NNUE) | 10 | 2 | 2 | 6 | **3.0** | **-126** |

| Engine | Suchtiefe/Zug | NPS | Knoten/Zug | Zeit/Zug |
|--------|---------------|-----|------------|----------|
| **Stockfish 19** | **23.3** | 1,379,756 | 166K | 0.120s |
| **SiCE 0.3.16** | **14.4** | **1,838,406** | 203K | 0.110s |
| **Arasan v24.2.2** | 15.2 | 792,616 | 93K | 0.118s |

### Kritische Erkenntnisse

- **Suchtiefe-Lücke**: Stockfish 23.3 vs SiCE 14.4 = **-8.9 Halbzüge**
- **NPS-Paradox**: SiCE hat höheren NPS (1.84M) als Stockfish (1.38M), erreicht aber nur 62% der Suchtiefe
- **Gegen Arasan**: SiCE gewinnt mit +126 Elo bei ähnlicher Suchtiefe (14.4 vs 15.2)
- **Fazit**: Algorithmus-Ineffizienz, kein Hardware-Limit
- **Optimierungsauftrag**: [ME-124](https://linear.app/merdmann/issue/ME-124/p1-sice-suchtiefe-optimieren-hauptursache-fuer-elo-verlust-gegen)
- **Detaillierte Analyse**: [OPTIMIZATION_REPORT_M91_M92.md](OPTIMIZATION_REPORT_M91_M92.md)

## 📊 Linear Issues

- **ME-124**: 🎯 **P1 Optimierungsauftrag für Claude** - Suchtiefe optimieren (Hauptursache für Elo-Verlust)
- **ME-91**: 🔄 Aktualisiert - Vergleichstests gegen Stockfish, 10 Testpartien durchgeführt, ME-124 erstellt
- **ME-92**: 🔄 Aktualisiert - Referenz-Engine auf Stockfish 19 ARM, Arasan hinzugefügt, ME-124 erstellt (blockiert durch ME-118)

## 🔗 Links

- **Banksia CLI**: https://github.com/lucasart/banksia-cli
- **Fastchess**: https://github.com/ianfab/fastchess
- **Stockfish**: https://stockfishchess.org/
- **Arasan**: https://www.arasanchess.org/
- **Syzygy Tablebases**: https://syzygy-tables.com/
