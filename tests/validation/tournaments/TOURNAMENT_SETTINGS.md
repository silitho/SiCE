# SiCE Tournament Einstellungen - Referenz

**Letzte Aktualisierung**: 2025-01-XX  
**Version**: SiCE 0.3.23  
**Zweck**: Dokumentation aller Tournament-Konfigurationen für zukünftige Tests

---

## 🎯 Übersicht

| Tournament-Manager | Typ | Zeitkontrolle | Partien | Dauer | Status |
|-------------------|-----|---------------|---------|-------|--------|
| **Fastchess** | Match-basiert | **tc=10+0** | 12 | ~3-4 Min. | ✅ Aktiv |
| **Banksia** | Round-Robin | **movetime 0.01** | 30 | ~5 Min. | ✅ Aktiv |

---

## 🏁 Fastchess Tournament

### Grundeinstellungen
```bash
# Hauptskript
./tools/run_fastchess_all.sh

# Zeitkontrolle (korrigiert auf 10ms)
TIME_CONTROL="10+0"  # 10ms pro Zug + 0ms Increment

# Konfiguration
ROUNDS=2
CONCURRENCY=1  # Sequentiell (1 Partie nach der anderen)
HASH_SIZE=256  # MB
THREADS=1
SYZYGY_PATH="/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"
OPENINGS_FILE="./openings/fastchess.epd"
```

### Engines
| Engine | Pfad | Hash | Threads | SyzygyPath | Besondere Optionen |
|--------|------|------|---------|-----------|-------------------|
| **SiCE** | `./engines/sice/sice` | 256 MB | 1 | `$SYZYGY_PATH` | - |
| **Stockfish** | `./engines/stockfish/stockfish` | 256 MB | 1 | `$SYZYGY_PATH` | - |
| **Arasan** | `./engines/arasan/arasan` | 256 MB | 1 | `$SYZYGY_PATH` | `Use_NNUE=false`, `SyzygyTbPath` (nicht SyzygyPath) |

### Matchups & Partien
- **SiCE vs Stockfish**: 10 Spiele (5 pro Farbe pro Runde × 2 Runden)
- **SiCE vs Arasan**: 10 Spiele
- **Stockfish vs Arasan**: 10 Spiele
- **Gesamt**: 12 Partien (2 Runden × 3 Matchups)

### Fastchess-Befehl (manuell)
```bash
./tools/fastchess/fastchess \
  -engine cmd=./engines/sice/sice name=SiCE option.Hash=256 option.Threads=1 option.SyzygyPath="$SYZYGY_PATH" \
  -engine cmd=./engines/stockfish/stockfish name=Stockfish option.Hash=256 option.Threads=1 option.SyzygyPath="$SYZYGY_PATH" \
  -engine cmd=./engines/arasan/arasan name=Arasan option.Hash=256 option.Threads=1 option.Use_NNUE=false option.SyzygyTbPath="$SYZYGY_PATH" \
  -each tc=10+0 \
  -rounds 2 \
  -concurrency 1 \
  -openings file=./openings/fastchess.epd format=epd order=sequential \
  -pgnout file=./results/fastchess/output.pgn notation=san append=false \
  -resign movecount=3 score=1000 \
  -draw movenumber=34 movecount=8 score=20 \
  -maxmoves 200
```

### Konfigurationen
- **Haupt**: `config/fastchess/sice_vs_all.json`
- **Alternativ**: `config/fastchess/sice_vs_arasan.json`, `config/fastchess/sice_vs_stockfish.json`
- **Global**: `config.json` (für alle Engines)

### Letztes Ergebnis (2025-01-XX)
```
Rank Name                             Elo        +/-      Games      Score
   1 Stockfish                        inf        nan          8     100.0%
   2 SiCE                         -136.97        nan          8      31.2%
   3 Arasan                       -254.73        nan          8      18.8%
```

---

## 🌳 Banksia Tournament

### Grundeinstellungen
```bash
# Hauptskript
./tools/run_banksia_all.sh

# Konfiguration
CONFIG_FILE="./config/banksia/sice_vs_all.json"
CONCURRENCY=1
```

### Banksia-Konfiguration (sice_vs_all.json)
```json
{
  "base": {
    "type": "roundrobin",
    "games per pair": 10,
    "concurrency": 1,
    "event": "SiCE vs All Engines",
    "site": "macOS ARM - Apple Silicon",
    "ponder": false,
    "swap pair sides": true
  },
  "time control": {
    "mode": "movetime",
    "time": 0.01,  // 10ms pro Zug
    "increment": 0,
    "margin": 0.8
  },
  "players": ["Arasan v24.2.2", "SiCE 0.3.23", "Stockfish 19"],
  "endgames": {
    "syzygypath": "/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"
  },
  "override options": {
    "base": {
      "memory": 256,
      "threads": 1,
      "syzygypath": "/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6"
    }
  }
}
```

### Engines (aus engines.json)
| Engine | idName | Pfad | Hash | Threads | SyzygyPath |
|--------|--------|------|------|---------|-----------|
| **SiCE** | `SiCE 0.3.23` | `./engines/sice/sice` | 64 MB | 1 | `/Users/michael_erdmann/.../syzygy/3-4-5-6` |
| **Stockfish** | `Stockfish 19` | `./engines/stockfish/stockfish` | 16 MB | 1 | `/Users/michael_erdmann/.../syzygy/3-4-5-6` |
| **Arasan** | `Arasan v24.2.2` | `./engines/arasan/arasan` | 32 MB | 1 | `/Users/michael_erdmann/.../syzygy/3-4-5-6` |

**Hinweis**: Banksia überschreibt die Hash- und Syzygy-Einstellungen aus der Konfiguration.

### Matchups & Partien
- **SiCE vs Stockfish**: 10 Spiele (Round-Robin)
- **SiCE vs Arasan**: 10 Spiele
- **Stockfish vs Arasan**: 10 Spiele
- **Gesamt**: 30 Partien

### Letztes Ergebnis (2025-01-XX)
```
  #  name            games    wins   draws  losses   score    elo
  1. Stockfish 19       20      20       0       0      20    579
  2. SiCE 0.3.23        20      10       0      10      10      0
  3. Arasan v24.2.2     20       0       0      20       0   -579
```

---

## ⚙️ Wichtige Einstellungen

### Zeitkontrolle
| Parameter | Fastchess | Banksia | Einheit |
|-----------|-----------|---------|---------|
| **Zeit pro Zug** | 10ms | 10ms | Millisekunden |
| **Increment** | 0ms | 0ms | Millisekunden |
| **tc-Format** | `tc=10+0` | `movetime: 0.01` | - |

**Hinweis**: Beide Manager verwenden 10ms pro Zug für schnelle Tests. Für realistische Tournaments:
- **Schnell**: 50+0 oder 100+0
- **Normal**: 500+100 oder 1000+100
- **Langsam**: 5000+100 (5 Sekunden pro Zug)

### Syzygy Tablebases
- **Pfad**: `/Users/michael_erdmann/Documents/chessdata/Tablebases/syzygy/3-4-5-6`
- **SiCE**: `SyzygyPath` Option
- **Stockfish**: `SyzygyPath` Option
- **Arasan**: `SyzygyTbPath` Option (Achtung: anderer Name!)

### Eröffnungen
- **Fastchess**: `./openings/fastchess.epd` (EPD-Format)
- **Banksia**: `./openings/fastchess.epd` (EPD-Format, in Konfiguration)
- **Hinweis**: Fastchess unterstützt nur EPD, nicht PGN

---

## 📁 Wichtige Dateien

### Skripte
```
tests/validation/tournaments/
├── tools/
│   ├── run_tournament.sh          # Interaktives Menü für beide Manager
│   ├── run_fastchess_all.sh        # Fastchess mit allen 3 Engines
│   ├── run_banksia_all.sh          # Banksia mit allen 3 Engines
│   └── run_full_tournament.sh      # Beide Manager nacheinander
├── config/
│   ├── fastchess/
│   │   ├── sice_vs_all.json        # Fastchess Hauptkonfig
│   │   ├── sice_vs_arasan.json     # Nur SiCE vs Arasan
│   │   └── sice_vs_stockfish.json  # Nur SiCE vs Stockfish
│   ├── banksia/
│   │   └── sice_vs_all.json        # Banksia Hauptkonfig
│   └── config.json                 # Fastchess Global-Konfig
└── engines.json                    # Engine-Definitionen für Banksia
```

### Ausgabeverzeichnisse
```
tests/validation/tournaments/
├── results/
│   ├── fastchess/
│   │   └── all_3_engines/
│   │       └── *.pgn               # PGN-Dateien mit allen Partien
│   └── banksia/
│       └── all_3_engines/
│           ├── games.pgn           # Alle Partien
│           ├── results.txt         # Zusammenfassung
│           └── logs/               # Engine-Logs
└── openings/
    └── fastchess.epd               # Eröffnungsbuch
```

---

## 🔧 Wichtige Befehle

### Fastchess
```bash
# Alle 3 Engines
cd tests/tournaments && ./tools/run_fastchess_all.sh

# Einzelne Matchups
./tools/fastchess/fastchess \
  -engine cmd=./engines/sice/sice name=SiCE \
  -engine cmd=./engines/stockfish/stockfish name=Stockfish \
  -each tc=10+0 -rounds 2 -concurrency 1 \
  -openings file=./openings/fastchess.epd \
  -pgnout file=./results/test.pgn
```

### Banksia
```bash
# Alle 3 Engines
cd tests/tournaments && ./tools/run_banksia_all.sh

# Mit Konfiguration
./tools/banksia/banksia -t config/banksia/sice_vs_all.json -yes
```

### SiCE Build aktualisieren
```bash
# Manuell
cp /Users/michael_erdmann/Projekte/SiCE/build/sice ./engines/sice/sice
chmod +x ./engines/sice/sice

# Automativ (im Skript)
./tools/copy_sice.sh
```

---

## 📊 Performance-Daten (10ms pro Zug)

### Fastchess
- **Durchschnittliche Zeit pro Partie**: ~17-18 Sekunden (12 Partien in 3:33 Min.)
- **Zeit pro Zug**: ~0,4-0,5ms (bei 40 Zügen pro Partie)
- **Nodes pro Zug**: ~15K (SiCE)
- **Tiefe pro Zug**: ~13 (SiCE)

### Banksia
- **Durchschnittliche Zeit pro Partie**: ~10 Sekunden (30 Partien in ~5 Min.)
- **Zeit pro Zug**: ~0,1ms (theoretisch 10ms, aber mit Overhead)
- **Nodes pro Zug**: 
  - Stockfish: ~11K
  - SiCE: ~15K
  - Arasan: ~7K
- **Tiefe pro Zug**:
  - Stockfish: ~22,9
  - SiCE: ~13,2
  - Arasan: ~8,4

---

## 💡 Tipps für zukünftige Tournaments

### 1. Zeitkontrolle anpassen
- **Schnelltest**: `tc=10+0` oder `movetime 0.01` (10ms)
- **Standardtest**: `tc=100+0` oder `movetime 0.1` (100ms)
- **Qualitätstest**: `tc=1000+100` (1s + 0,1s Increment)

### 2. Partienanzahl
- **Schnell**: 10 Partien pro Matchup
- **Standard**: 50-100 Partien pro Matchup
- **Statistisch signifikant**: 500+ Partien pro Matchup

### 3. Engines vorbereiten
- Immer **neuesten SiCE Build kopieren** vor dem Tournament
- Syzygy-Pfad prüfen (muss existieren)
- Hash-Größe anpassen (256 MB ist gut für Tests)
- Threads auf 1 setzen für reproduzierbare Ergebnisse

### 4. Probleme beheben
- **SiCE startet nicht**: Binary neu kopieren (altes könnte inkonsistent sein)
- **Arasan Warnung**: `Use_NNUE=false` in Optionen setzen
- **Syzygy nicht gefunden**: Pfad in Konfiguration prüfen

---

## 📝 Letzte Änderungen

| Datum | Änderung | Datei | Grund |
|-------|----------|------|-------|
| 2025-01-XX | Zeitkontrolle auf 10ms reduziert | Alle Fastchess-Konfigs | Schnellere Tests |
| 2025-01-XX | SiCE Binary neu kopiert | engines/sice/sice | Altes war inkonsistent |
| 2025-01-XX | Dokumentation erstellt | TOURNAMENT_SETTINGS.md | Referenz für Zukunft |

---

## 🔗 Verweise

- [Fastchess Documentation](https://github.com/petero2b/fastchess)
- [Banksia Documentation](https://github.com/niklasf/banksia)
- [SiCE README](../README.md)
- [Test-Dokumentation](../TEST_STATUS.md)
