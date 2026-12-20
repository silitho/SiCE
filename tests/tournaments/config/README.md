# Tournament Konfigurationen

Dieser Ordner enthält die Konfigurationsdateien für Banksia und Fastchess.

## Verzeichnisstruktur

```
config/
├── banksia/
│   ├── sice_vs_stockfish.json    # SiCE vs Stockfish (10 Partien)
│   ├── sice_vs_arasan.json       # SiCE vs Arasan non-NNUE (10 Partien)
│   └── sice_vs_all.json          # Rundenturnier: SiCE vs Stockfish vs Arasan
└── fastchess/
    ├── sice_vs_stockfish.json    # SiCE vs Stockfish (10 Partien)
    ├── sice_vs_arasan.json       # SiCE vs Arasan non-NNUE (10 Partien)
    └── sice_vs_all.json          # Rundenturnier: SiCE vs Stockfish vs Arasan
```

## Gemeinsame Einstellungen

### Zeitkontrolle
- **Modus**: Standard (40 Züge in 1.0 Sekunde + 0.1 Sekunde Increment)
- **Banksia**: `"time": 1.0, "increment": 0.1, "moves": 40`
- **Fastchess**: `"movetime": 1000, "increment": 100`

### Engine-Optionen
- **Hash**: 256 MB
- **Threads**: 1 (für fairen Vergleich)
- **Syzygy**: Aktiviert mit Pfad `/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6`
- **Arasan-spezifisch**: `"Use NNUE": false` (non-NNUE Modus)

### Eröffnungsbuch
- **Pfad**: `./openings/diverse_openings.pgn`
- **Modus**: Sequential (nacheinander durchgehen)

### Tabellenbasen
- **Pfad**: `/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6`
- **Maximale Stücke**: 6
- **Syzygy Adjudication**: Aktiviert

## Tournament-Typen

### Einzelmatch (1 vs 1)
- **sice_vs_stockfish.json**: Direktvergleich SiCE gegen Stockfish
- **sice_vs_arasan.json**: Direktvergleich SiCE gegen Arasan (non-NNUE)

### Rundenturnier (Round-Robin)
- **sice_vs_all.json**: Alle drei Engines spielen gegeneinander
  - SiCE vs Stockfish
  - SiCE vs Arasan
  - Stockfish vs Arasan

## Ausgabeverzeichnisse

Die Ergebnisse werden in den entsprechenden `results/`-Verzeichnissen abgelegt:

```
results/
├── banksia/
│   ├── sice_vs_stockfish/
│   │   ├── games.pgn
│   │   ├── results.txt
│   │   └── logs/
│   ├── sice_vs_arasan/
│   │   ├── games.pgn
│   │   ├── results.txt
│   │   └── logs/
│   └── sice_vs_all/
│       ├── games.pgn
│       ├── results.txt
│       └── logs/
└── fastchess/
    ├── sice_vs_stockfish/
    ├── sice_vs_arasan/
    └── sice_vs_all/
```

## Verwendung

### Banksia

```bash
# Einzelmatch SiCE vs Stockfish
./tools/banksia/banksia -t config/banksia/sice_vs_stockfish.json -yes

# Einzelmatch SiCE vs Arasan
./tools/banksia/banksia -t config/banksia/sice_vs_arasan.json -yes

# Rundenturnier mit allen Engines
./tools/banksia/banksia -t config/banksia/sice_vs_all.json -yes
```

### Fastchess

```bash
# Einzelmatch SiCE vs Stockfish
./tools/fastchess/fastchess -c config/fastchess/sice_vs_stockfish.json

# Einzelmatch SiCE vs Arasan
./tools/fastchess/fastchess -c config/fastchess/sice_vs_arasan.json

# Rundenturnier mit allen Engines
./tools/fastchess/fastchess -c config/fastchess/sice_vs_all.json
```

## Hinweise

- Die Konfigurationen verwenden relative Pfade ab dem `tests/tournaments/`-Verzeichnis
- Vor jedem Tournament wird automatisch der aktuelle SiCE Build verwendet (via `./tools/copy_sice.sh`)
- Alle Engines nutzen dieselben Eröffnungsbücher und Tabellenbasen für faire Bedingungen
